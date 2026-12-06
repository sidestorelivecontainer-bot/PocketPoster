#import "PocketPosterHomeViewController.h"
#import "RootTabBarController.h"
#import "BQCore.h"
#import "EscapeEngine.h"
#import "BQUI.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>

static NSString * const kPPWelcomeShownKey = @"PPWelcomePresentationShown";

static void PPOpenExternalURLString(NSString *urlString) {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) return;
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

static NSURL * PPCopyToLocalImportsIfNeeded(NSURL *sourceURL) {
    if (!sourceURL) return nil;
    BOOL secured = [sourceURL startAccessingSecurityScopedResource];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *docsURL = [[fm URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    NSURL *importsDir = [docsURL URLByAppendingPathComponent:@"PocketPosterImports" isDirectory:YES];
    [fm createDirectoryAtURL:importsDir withIntermediateDirectories:YES attributes:nil error:nil];

    NSString *baseName = sourceURL.lastPathComponent.length ? sourceURL.lastPathComponent : @"wallpaper.tendies";
    NSURL *dstURL = [importsDir URLByAppendingPathComponent:baseName];
    [fm removeItemAtURL:dstURL error:nil];

    BOOL copied = NO;
    NSError *err = nil;
    if ([sourceURL.path isEqualToString:dstURL.path]) {
        copied = [fm fileExistsAtPath:dstURL.path];
    } else {
        copied = [fm copyItemAtURL:sourceURL toURL:dstURL error:&err];
        if (!copied) {
            NSData *data = [NSData dataWithContentsOfURL:sourceURL options:0 error:nil];
            if (data.length > 0) {
                copied = [data writeToURL:dstURL atomically:YES];
            }
        }
    }

    if (secured) {
        [sourceURL stopAccessingSecurityScopedResource];
    }
    return copied ? dstURL : sourceURL;
}

static void PPApplyWallpaperPackageAtURL(UIViewController *hostVC, NSURL *fileURL) {
    if (!fileURL || !hostVC) return;

    BQBusyView *busy = [BQBusyView showInView:hostVC.view text:NSLocalizedString(@"Импорт и применение...", nil)];
    dispatch_async(BQWorkQueue(), ^{
        NSURL *localURL = PPCopyToLocalImportsIfNeeded(fileURL);
        BQCoreInit();
        int installedCount = 0;
        NSString *err = nil;
        BOOL ok = BQApplyTendies(localURL, &installedCount, &err);
        if (ok) {
            BQOpenPosterBoard();
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (ok) {
                BQAlert(hostVC,
                        NSLocalizedString(@"Готово", nil),
                        NSLocalizedString(@"Файл .tendies импортирован и применён.", nil));
            } else {
                NSString *fileName = localURL.lastPathComponent ?: @"file.tendies";
                NSString *msg = [NSString stringWithFormat:
                    NSLocalizedString(@"Файл сохранён в PocketPosterImports (%@).\n%@", nil),
                    fileName,
                    err ?: NSLocalizedString(@"Применение через системный контейнер недоступно в песочнице.", nil)];
                BQAlert(hostVC, NSLocalizedString(@"Импортировано", nil), msg);
            }
        });
    });
}

#pragma mark - Вкладка «Исследуйте»

@interface PocketPosterExploreViewController : UIViewController <WKNavigationDelegate, WKDownloadDelegate>
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) UIProgressView *progressView;
@end

@implementation PocketPosterExploreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    UIColor *flatBg = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    self.view.backgroundColor = flatBg;

    UINavigationBarAppearance *navApp = [[UINavigationBarAppearance alloc] init];
    [navApp configureWithOpaqueBackground];
    navApp.backgroundColor = [UIColor whiteColor];
    navApp.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.12];
    self.navigationController.navigationBar.standardAppearance = navApp;
    self.navigationController.navigationBar.scrollEdgeAppearance = navApp;
    self.navigationController.navigationBar.translucent = NO;

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh
                             target:self
                             action:@selector(didTapReload)];

    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;

    self.webView = [[WKWebView alloc] initWithFrame:CGRectZero configuration:cfg];
    self.webView.translatesAutoresizingMaskIntoConstraints = NO;
    self.webView.navigationDelegate = self;
    self.webView.backgroundColor = flatBg;
    self.webView.scrollView.backgroundColor = flatBg;
    [self.view addSubview:self.webView];

    self.progressView = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.progressView.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressView.progressTintColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    [self.view addSubview:self.progressView];

    [self.webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:nil];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.progressView.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [self.progressView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.progressView.heightAnchor constraintEqualToConstant:2.0],

        [self.webView.topAnchor constraintEqualToAnchor:self.progressView.bottomAnchor],
        [self.webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.webView.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor]
    ]];

    NSURL *url = [NSURL URLWithString:@"https://cowabun.ga/wallpapers"];
    if (url) {
        [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
    }
}

- (void)dealloc {
    @try {
        [self.webView removeObserver:self forKeyPath:@"estimatedProgress"];
    } @catch (__unused NSException *e) {}
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey,id> *)change
                       context:(void *)context {
    if (object == self.webView && [keyPath isEqualToString:@"estimatedProgress"]) {
        double p = self.webView.estimatedProgress;
        self.progressView.hidden = (p >= 1.0);
        [self.progressView setProgress:(float)p animated:YES];
    }
}

- (void)didTapReload {
    [self.webView reload];
}

- (BOOL)pp_isWallpaperFileURL:(NSURL *)url {
    NSString *ext = url.pathExtension.lowercaseString;
    if ([ext isEqualToString:@"tendies"] || [ext isEqualToString:@"zip"]) {
        return YES;
    }
    NSString *lower = url.absoluteString.lowercaseString;
    return [lower containsString:@".tendies"] || [lower containsString:@"/download"];
}

- (void)pp_installDownloadedFileAtURL:(NSURL *)tempFile suggestedName:(NSString *)suggestedName {
    NSString *cleanName = suggestedName.length ? suggestedName : @"wallpaper.tendies";
    if (![cleanName.lowercaseString hasSuffix:@".tendies"] && ![cleanName.lowercaseString hasSuffix:@".zip"]) {
        cleanName = [cleanName stringByAppendingString:@".tendies"];
    }
    NSString *dstPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                         [NSString stringWithFormat:@"%@-%@", NSUUID.UUID.UUIDString, cleanName]];
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm removeItemAtPath:dstPath error:nil];
    if (![fm copyItemAtPath:tempFile.path toPath:dstPath error:nil]) {
        return;
    }
    PPApplyWallpaperPackageAtURL(self, [NSURL fileURLWithPath:dstPath]);
}

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    if (!url) {
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }
    if (navigationAction.shouldPerformDownload || [self pp_isWallpaperFileURL:url]) {
        decisionHandler(WKNavigationActionPolicyDownload);
        return;
    }
    decisionHandler(WKNavigationActionPolicyAllow);
}

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse
                decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler {
    NSURL *url = navigationResponse.response.URL;
    NSString *mime = navigationResponse.response.MIMEType.lowercaseString ?: @"";
    BOOL isArchiveMIME = [mime containsString:@"zip"] || [mime containsString:@"octet-stream"];
    if (!navigationResponse.canShowMIMEType || isArchiveMIME || (url && [self pp_isWallpaperFileURL:url])) {
        decisionHandler(WKNavigationResponsePolicyDownload);
        return;
    }
    decisionHandler(WKNavigationResponsePolicyAllow);
}

- (void)webView:(WKWebView *)webView navigationAction:(WKNavigationAction *)navigationAction didBecomeDownload:(WKDownload *)download {
    download.delegate = self;
}

- (void)webView:(WKWebView *)webView navigationResponse:(WKNavigationResponse *)navigationResponse didBecomeDownload:(WKDownload *)download {
    download.delegate = self;
}

- (void)download:(WKDownload *)download
decideDestinationUsingResponse:(NSURLResponse *)response
               suggestedFilename:(NSString *)suggestedFilename
               completionHandler:(void (^)(NSURL * _Nullable))completionHandler {
    NSString *safeName = suggestedFilename.length ? suggestedFilename : @"cowabunga.tendies";
    NSString *target = [NSTemporaryDirectory() stringByAppendingPathComponent:
                        [NSString stringWithFormat:@"dl-%@-%@", NSUUID.UUID.UUIDString, safeName]];
    [[NSFileManager defaultManager] removeItemAtPath:target error:nil];
    objc_setAssociatedObject(download, "pp_dest_path", target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(download, "pp_suggested_name", safeName, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    completionHandler([NSURL fileURLWithPath:target]);
}

- (void)downloadDidFinish:(WKDownload *)download {
    NSString *target = objc_getAssociatedObject(download, "pp_dest_path");
    NSString *name = objc_getAssociatedObject(download, "pp_suggested_name");
    if (target.length) {
        [self pp_installDownloadedFileAtURL:[NSURL fileURLWithPath:target] suggestedName:name];
        [[NSFileManager defaultManager] removeItemAtPath:target error:nil];
    }
}

- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(NSData *)resumeData {
    NSString *target = objc_getAssociatedObject(download, "pp_dest_path");
    if (target.length) {
        [[NSFileManager defaultManager] removeItemAtPath:target error:nil];
    }
}

@end

#pragma mark - Экран Info с нажимаемыми ссылками

@interface PPInfoSheetViewController : UIViewController
@end

@implementation PPInfoSheetViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    titleLbl.text = NSLocalizedString(@"Info", nil);
    titleLbl.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    titleLbl.textColor = [UIColor blackColor];
    [self.view addSubview:titleLbl];

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 14;
    [self.view addSubview:card];

    NSArray<NSDictionary *> *links = @[
        @{
            @"title": @"Telegram: @ios_slide",
            @"sel": NSStringFromSelector(@selector(openTGUser))
        },
        @{
            @"title": @"Telegram канал: @iostechdrisna",
            @"sel": NSStringFromSelector(@selector(openTGChannel))
        },
        @{
            @"title": @"Друг в Telegram: @blin4k777",
            @"sel": NSStringFromSelector(@selector(openFriendTG))
        },
        @{
            @"title": @"TikTok: @iosslide",
            @"sel": NSStringFromSelector(@selector(openTikTok))
        }
    ];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 0;
    [card addSubview:stack];

    for (NSInteger i = 0; i < (NSInteger)links.count; i++) {
        NSDictionary *item = links[i];
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.translatesAutoresizingMaskIntoConstraints = NO;
        btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        btn.contentEdgeInsets = UIEdgeInsetsMake(14, 16, 14, 16);
        btn.tintColor = appleBlue;
        [btn setTitle:item[@"title"] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
        [btn addTarget:self action:NSSelectorFromString(item[@"sel"]) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:btn];

        if (i + 1 < (NSInteger)links.count) {
            UIView *sep = [[UIView alloc] init];
            sep.translatesAutoresizingMaskIntoConstraints = NO;
            sep.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.08];
            [sep.heightAnchor constraintEqualToConstant:1.0].active = YES;
            [stack addArrangedSubview:sep];
        }
    }

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [titleLbl.topAnchor constraintEqualToAnchor:safe.topAnchor constant:24],
        [titleLbl.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [titleLbl.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [card.topAnchor constraintEqualToAnchor:titleLbl.bottomAnchor constant:18],
        [card.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [stack.topAnchor constraintEqualToAnchor:card.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor]
    ]];
}

- (void)openTGUser {
    PPOpenExternalURLString(@"https://t.me/ios_slide");
}

- (void)openTGChannel {
    PPOpenExternalURLString(@"https://t.me/iostechdrisna");
}

- (void)openFriendTG {
    PPOpenExternalURLString(@"https://t.me/blin4k777");
}

- (void)openTikTok {
    PPOpenExternalURLString(@"https://www.tiktok.com/@iosslide?_r=1&_t=ZS-9C0eWK7iJg0");
}

@end

#pragma mark - Настройки

@interface PocketPosterSettingsViewController : UIViewController
@end

@implementation PocketPosterSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBarHidden = YES;

    UIColor *flatBg = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    UIColor *actionRed = [UIColor colorWithRed:0.88 green:0.22 blue:0.20 alpha:1.0];
    self.view.backgroundColor = flatBg;

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;

    UIButton *backBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    backBtn.translatesAutoresizingMaskIntoConstraints = NO;
    backBtn.tintColor = appleBlue;
    [backBtn setTitle:NSLocalizedString(@"< Pocket Poster", nil) forState:UIControlStateNormal];
    backBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    [backBtn addTarget:self action:@selector(didTapBack) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:backBtn];

    UIImageView *gearHeaderIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"gearshape"]];
    gearHeaderIcon.translatesAutoresizingMaskIntoConstraints = NO;
    gearHeaderIcon.tintColor = [UIColor secondaryLabelColor];
    [self.view addSubview:gearHeaderIcon];

    UILabel *sectionTitle = [[UILabel alloc] init];
    sectionTitle.translatesAutoresizingMaskIntoConstraints = NO;
    sectionTitle.text = NSLocalizedString(@"ДЕЙСТВИЯ", nil);
    sectionTitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    sectionTitle.textColor = [UIColor secondaryLabelColor];
    [self.view addSubview:sectionTitle];

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 14;
    [self.view addSubview:card];

    UIButton *replayBtn = [self makeRowButtonWithTitle:NSLocalizedString(@"Воспроизвести инструкцию\nзаново", nil)
                                                 icon:@"questionmark.circle"
                                                color:appleBlue
                                               action:@selector(didTapReplayGuide)];

    UIView *sep1 = [[UIView alloc] init];
    sep1.translatesAutoresizingMaskIntoConstraints = NO;
    sep1.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.08];

    UIButton *clearCacheBtn = [self makeRowButtonWithTitle:NSLocalizedString(@"Очистить кэш приложения", nil)
                                                     icon:@"trash"
                                                    color:actionRed
                                                   action:@selector(didTapClearCache)];

    UIView *sep2 = [[UIView alloc] init];
    sep2.translatesAutoresizingMaskIntoConstraints = NO;
    sep2.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.08];

    UIButton *resetCarPlayBtn = [self makeRowButtonWithTitle:NSLocalizedString(@"Сбросить примененные обои\nCarPlay", nil)
                                                       icon:@"trash"
                                                      color:actionRed
                                                     action:@selector(didTapResetCarPlay)];

    [card addSubview:replayBtn];
    [card addSubview:sep1];
    [card addSubview:clearCacheBtn];
    [card addSubview:sep2];
    [card addSubview:resetCarPlayBtn];

    UIButton *infoBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    infoBtn.translatesAutoresizingMaskIntoConstraints = NO;
    infoBtn.backgroundColor = [UIColor whiteColor];
    infoBtn.tintColor = appleBlue;
    infoBtn.layer.cornerRadius = 12;
    infoBtn.layer.borderWidth = 1.0;
    infoBtn.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.08].CGColor;
    [infoBtn setTitle:NSLocalizedString(@"Info", nil) forState:UIControlStateNormal];
    infoBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [infoBtn addTarget:self action:@selector(didTapInfo) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:infoBtn];

    [NSLayoutConstraint activateConstraints:@[
        [backBtn.topAnchor constraintEqualToAnchor:safe.topAnchor constant:8],
        [backBtn.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12],
        [backBtn.heightAnchor constraintEqualToConstant:36],

        [gearHeaderIcon.topAnchor constraintEqualToAnchor:backBtn.bottomAnchor constant:20],
        [gearHeaderIcon.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:22],
        [gearHeaderIcon.widthAnchor constraintEqualToConstant:16],
        [gearHeaderIcon.heightAnchor constraintEqualToConstant:16],

        [sectionTitle.centerYAnchor constraintEqualToAnchor:gearHeaderIcon.centerYAnchor],
        [sectionTitle.leadingAnchor constraintEqualToAnchor:gearHeaderIcon.trailingAnchor constant:10],
        [sectionTitle.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [card.topAnchor constraintEqualToAnchor:gearHeaderIcon.bottomAnchor constant:12],
        [card.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [replayBtn.topAnchor constraintEqualToAnchor:card.topAnchor],
        [replayBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [replayBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [replayBtn.heightAnchor constraintEqualToConstant:54],

        [sep1.topAnchor constraintEqualToAnchor:replayBtn.bottomAnchor],
        [sep1.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [sep1.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [sep1.heightAnchor constraintEqualToConstant:1.0],

        [clearCacheBtn.topAnchor constraintEqualToAnchor:sep1.bottomAnchor],
        [clearCacheBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [clearCacheBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [clearCacheBtn.heightAnchor constraintEqualToConstant:50],

        [sep2.topAnchor constraintEqualToAnchor:clearCacheBtn.bottomAnchor],
        [sep2.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [sep2.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [sep2.heightAnchor constraintEqualToConstant:1.0],

        [resetCarPlayBtn.topAnchor constraintEqualToAnchor:sep2.bottomAnchor],
        [resetCarPlayBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [resetCarPlayBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [resetCarPlayBtn.heightAnchor constraintEqualToConstant:54],
        [resetCarPlayBtn.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],

        [infoBtn.topAnchor constraintEqualToAnchor:card.bottomAnchor constant:18],
        [infoBtn.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [infoBtn.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [infoBtn.heightAnchor constraintEqualToConstant:48]
    ]];
}

- (UIButton *)makeRowButtonWithTitle:(NSString *)title
                                icon:(NSString *)iconName
                               color:(UIColor *)color
                              action:(SEL)action {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    [btn addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];

    UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:iconName]];
    iv.translatesAutoresizingMaskIntoConstraints = NO;
    iv.tintColor = color;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.userInteractionEnabled = NO;
    [btn addSubview:iv];

    UILabel *lbl = [[UILabel alloc] init];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    lbl.text = title;
    lbl.textColor = color;
    lbl.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
    lbl.numberOfLines = 2;
    lbl.userInteractionEnabled = NO;
    [btn addSubview:lbl];

    [NSLayoutConstraint activateConstraints:@[
        [iv.leadingAnchor constraintEqualToAnchor:btn.leadingAnchor constant:16],
        [iv.centerYAnchor constraintEqualToAnchor:btn.centerYAnchor],
        [iv.widthAnchor constraintEqualToConstant:22],
        [iv.heightAnchor constraintEqualToConstant:22],

        [lbl.leadingAnchor constraintEqualToAnchor:iv.trailingAnchor constant:14],
        [lbl.trailingAnchor constraintEqualToAnchor:btn.trailingAnchor constant:-14],
        [lbl.centerYAnchor constraintEqualToAnchor:btn.centerYAnchor]
    ]];

    return btn;
}

- (void)didTapBack {
    if (self.navigationController) {
        [self.navigationController popViewControllerAnimated:YES];
    } else {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (void)didTapReplayGuide {
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:kPPWelcomeShownKey];
    if ([self.tabBarController isKindOfClass:[RootTabBarController class]]) {
        RootTabBarController *root = (RootTabBarController *)self.tabBarController;
        root.selectedIndex = 0;
        [root refreshDockSelection];
        [self didTapBack];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [root presentWelcomePresentation];
        });
    } else {
        [self didTapBack];
    }
}

- (void)didTapClearCache {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *contents = [fm contentsOfDirectoryAtPath:NSTemporaryDirectory() error:nil];
    for (NSString *name in contents) {
        [fm removeItemAtPath:[NSTemporaryDirectory() stringByAppendingPathComponent:name] error:nil];
    }
    BQAlert(self, NSLocalizedString(@"Готово", nil), NSLocalizedString(@"Кэш приложения очищен.", nil));
}

- (void)didTapResetCarPlay {
    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        NSString *err = nil;
        BOOL ok = BQResetPosterBoard(&err);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!ok) {
                BQAlert(self, NSLocalizedString(@"Ошибка", nil), err ?: NSLocalizedString(@"Не удалось сбросить обои CarPlay.", nil));
            }
        });
    });
}

- (void)didTapInfo {
    PPInfoSheetViewController *infoVC = [[PPInfoSheetViewController alloc] init];
    infoVC.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:infoVC animated:YES completion:nil];
}

@end

#pragma mark - Главный экран

@interface PocketPosterHomeViewController () <UIDocumentPickerDelegate>
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIButton *githubButton;
@property (nonatomic, strong) UIButton *gearButton;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *versionLabel;
@property (nonatomic, strong) UIButton *selectTendiesButton;
@property (nonatomic, strong) UILabel *actionsHeaderLabel;
@property (nonatomic, strong) UIButton *resetCollectionsButton;
@end

@implementation PocketPosterHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBarHidden = YES;

    UIColor *bgColor = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    self.view.backgroundColor = bgColor;

    self.scrollView = [[UIScrollView alloc] init];
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.backgroundColor = bgColor;
    [self.view addSubview:self.scrollView];

    self.contentView = [[UIView alloc] init];
    self.contentView.translatesAutoresizingMaskIntoConstraints = NO;
    self.contentView.backgroundColor = bgColor;
    [self.scrollView addSubview:self.contentView];

    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];

    self.githubButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.githubButton.translatesAutoresizingMaskIntoConstraints = NO;
    UIImageSymbolConfiguration *topIconCfg = [UIImageSymbolConfiguration configurationWithPointSize:24 weight:UIImageSymbolWeightRegular];
    [self.githubButton setImage:[UIImage systemImageNamed:@"link" withConfiguration:topIconCfg] forState:UIControlStateNormal];
    self.githubButton.tintColor = appleBlue;
    [self.githubButton addTarget:self action:@selector(didTapGitHub) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.githubButton];

    self.gearButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.gearButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.gearButton setImage:[UIImage systemImageNamed:@"gearshape" withConfiguration:topIconCfg] forState:UIControlStateNormal];
    self.gearButton.tintColor = appleBlue;
    [self.gearButton addTarget:self action:@selector(didTapGear) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.gearButton];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.text = @"Pocket Poster";
    self.titleLabel.textColor = [UIColor blackColor];
    self.titleLabel.font = [UIFont systemFontOfSize:36 weight:UIFontWeightBold];
    [self.contentView addSubview:self.titleLabel];

    UIImageView *infoIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"info.circle.fill"]];
    infoIcon.translatesAutoresizingMaskIntoConstraints = NO;
    infoIcon.tintColor = [UIColor systemGrayColor];
    infoIcon.contentMode = UIViewContentModeScaleAspectFit;
    [self.contentView addSubview:infoIcon];

    self.versionLabel = [[UILabel alloc] init];
    self.versionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.versionLabel.text = NSLocalizedString(@"ВЕРСИЯ 3.2.2 (BETA 3)", nil);
    self.versionLabel.textColor = [UIColor secondaryLabelColor];
    self.versionLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [self.contentView addSubview:self.versionLabel];

    self.selectTendiesButton = [self buildActionCardWithTitle:NSLocalizedString(@"Выбрать Tendies", nil)
                                                  systemImage:@"doc.badge.plus"
                                                    textColor:[UIColor colorWithRed:0.15 green:0.68 blue:0.32 alpha:1.0]
                                                     pillFill:[UIColor colorWithRed:0.831 green:0.953 blue:0.855 alpha:1.0]];
    [self.selectTendiesButton addTarget:self action:@selector(didTapSelectTendies) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.selectTendiesButton];

    UIImageView *wrenchIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"wrench.and.screwdriver"]];
    wrenchIcon.translatesAutoresizingMaskIntoConstraints = NO;
    wrenchIcon.tintColor = [UIColor secondaryLabelColor];
    wrenchIcon.contentMode = UIViewContentModeScaleAspectFit;
    [self.contentView addSubview:wrenchIcon];

    self.actionsHeaderLabel = [[UILabel alloc] init];
    self.actionsHeaderLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.actionsHeaderLabel.text = NSLocalizedString(@"ДЕЙСТВИЯ", nil);
    self.actionsHeaderLabel.textColor = [UIColor secondaryLabelColor];
    self.actionsHeaderLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    [self.contentView addSubview:self.actionsHeaderLabel];

    self.resetCollectionsButton = [self buildActionCardWithTitle:NSLocalizedString(@"Сбросить коллекции", nil)
                                                      systemImage:@"arrow.counterclockwise.circle"
                                                        textColor:[UIColor colorWithRed:0.92 green:0.24 blue:0.21 alpha:1.0]
                                                         pillFill:[UIColor colorWithRed:0.996 green:0.851 blue:0.847 alpha:1.0]];
    [self.resetCollectionsButton addTarget:self action:@selector(didTapResetCollections) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.resetCollectionsButton];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    UIView *dockAnchorView = nil;
    if ([self.tabBarController respondsToSelector:@selector(flatDockView)]) {
        dockAnchorView = [self.tabBarController valueForKey:@"flatDockView"];
    }
    NSLayoutYAxisAnchor *bottomLimitAnchor = dockAnchorView ? dockAnchorView.topAnchor : safe.bottomAnchor;

    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:bottomLimitAnchor],

        [self.contentView.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor],
        [self.contentView.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor],
        [self.contentView.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor],
        [self.contentView.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor],
        [self.contentView.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor],

        [self.githubButton.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [self.githubButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.githubButton.widthAnchor constraintEqualToConstant:36],
        [self.githubButton.heightAnchor constraintEqualToConstant:36],

        [self.gearButton.centerYAnchor constraintEqualToAnchor:self.githubButton.centerYAnchor],
        [self.gearButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.gearButton.widthAnchor constraintEqualToConstant:36],
        [self.gearButton.heightAnchor constraintEqualToConstant:36],

        [self.titleLabel.topAnchor constraintEqualToAnchor:self.githubButton.bottomAnchor constant:20],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [infoIcon.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:22],
        [infoIcon.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:36],
        [infoIcon.widthAnchor constraintEqualToConstant:16],
        [infoIcon.heightAnchor constraintEqualToConstant:16],

        [self.versionLabel.centerYAnchor constraintEqualToAnchor:infoIcon.centerYAnchor],
        [self.versionLabel.leadingAnchor constraintEqualToAnchor:infoIcon.trailingAnchor constant:12],
        [self.versionLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [self.selectTendiesButton.topAnchor constraintEqualToAnchor:self.versionLabel.bottomAnchor constant:24],
        [self.selectTendiesButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.selectTendiesButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.selectTendiesButton.heightAnchor constraintEqualToConstant:66],

        [wrenchIcon.topAnchor constraintEqualToAnchor:self.selectTendiesButton.bottomAnchor constant:28],
        [wrenchIcon.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:36],
        [wrenchIcon.widthAnchor constraintEqualToConstant:16],
        [wrenchIcon.heightAnchor constraintEqualToConstant:16],

        [self.actionsHeaderLabel.centerYAnchor constraintEqualToAnchor:wrenchIcon.centerYAnchor],
        [self.actionsHeaderLabel.leadingAnchor constraintEqualToAnchor:wrenchIcon.trailingAnchor constant:12],
        [self.actionsHeaderLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [self.resetCollectionsButton.topAnchor constraintEqualToAnchor:wrenchIcon.bottomAnchor constant:14],
        [self.resetCollectionsButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.resetCollectionsButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.resetCollectionsButton.heightAnchor constraintEqualToConstant:66],
        [self.resetCollectionsButton.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-18]
    ]];

    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        [EscapeEngine probeSurface];
        [EscapeEngine posterBoardContainer];
    });
}

- (UIButton *)buildActionCardWithTitle:(NSString *)title
                           systemImage:(NSString *)iconName
                             textColor:(UIColor *)textColor
                              pillFill:(UIColor *)pillFill {
    UIButton *outer = [UIButton buttonWithType:UIButtonTypeCustom];
    outer.translatesAutoresizingMaskIntoConstraints = NO;
    outer.backgroundColor = [UIColor whiteColor];
    outer.layer.cornerRadius = 16;
    outer.layer.masksToBounds = YES;
    outer.layer.borderWidth = 1.0;
    outer.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.06].CGColor;

    UIView *innerPill = [[UIView alloc] init];
    innerPill.translatesAutoresizingMaskIntoConstraints = NO;
    innerPill.backgroundColor = pillFill;
    innerPill.layer.cornerRadius = 11;
    innerPill.userInteractionEnabled = NO;
    [outer addSubview:innerPill];

    UIStackView *row = [[UIStackView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentCenter;
    row.spacing = 10;
    row.userInteractionEnabled = NO;
    [innerPill addSubview:row];

    UIImageSymbolConfiguration *iconCfg = [UIImageSymbolConfiguration configurationWithPointSize:19 weight:UIImageSymbolWeightMedium];
    UIImageView *iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:iconName withConfiguration:iconCfg]];
    iconView.translatesAutoresizingMaskIntoConstraints = NO;
    iconView.tintColor = textColor;
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    iconView.userInteractionEnabled = NO;
    [iconView setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [iconView setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = title;
    label.textColor = textColor;
    label.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    label.userInteractionEnabled = NO;
    [label setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
    [label setContentCompressionResistancePriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];

    [row addArrangedSubview:iconView];
    [row addArrangedSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [innerPill.topAnchor constraintEqualToAnchor:outer.topAnchor constant:7],
        [innerPill.bottomAnchor constraintEqualToAnchor:outer.bottomAnchor constant:-7],
        [innerPill.leadingAnchor constraintEqualToAnchor:outer.leadingAnchor constant:7],
        [innerPill.trailingAnchor constraintEqualToAnchor:outer.trailingAnchor constant:-7],

        [row.centerXAnchor constraintEqualToAnchor:innerPill.centerXAnchor],
        [row.centerYAnchor constraintEqualToAnchor:innerPill.centerYAnchor],
        [row.leadingAnchor constraintGreaterThanOrEqualToAnchor:innerPill.leadingAnchor constant:16],
        [row.trailingAnchor constraintLessThanOrEqualToAnchor:innerPill.trailingAnchor constant:-16],

        [iconView.widthAnchor constraintEqualToConstant:22],
        [iconView.heightAnchor constraintEqualToConstant:22]
    ]];

    return outer;
}

- (void)didTapSelectTendies {
    NSMutableArray<UTType *> *types = [NSMutableArray arrayWithArray:@[
        UTTypeItem,
        UTTypeData,
        UTTypeArchive,
        UTTypeZIP
    ]];
    UTType *tendiesType = [UTType importedTypeWithIdentifier:@"com.pocketposter.tendies" conformingToType:UTTypeArchive];
    if (tendiesType) {
        [types insertObject:tendiesType atIndex:0];
    }

    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    PPApplyWallpaperPackageAtURL(self, url);
}

- (void)didTapResetCollections {
    BQBusyView *busy = [BQBusyView showInView:self.view text:NSLocalizedString(@"Сброс коллекций...", nil)];
    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        NSString *err = nil;
        BOOL ok = BQResetPosterBoard(&err);
        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (!ok) {
                BQAlert(self, NSLocalizedString(@"Ошибка сброса", nil), err ?: NSLocalizedString(@"Не удалось сбросить коллекции.", nil));
            }
        });
    });
}

- (void)didTapGitHub {
    PPOpenExternalURLString(@"https://github.com/sidestorelivecontainer-bot/PocketPoster");
}

- (void)didTapGear {
    PocketPosterSettingsViewController *settingsVC = [[PocketPosterSettingsViewController alloc] init];
    if (self.navigationController) {
        [self.navigationController pushViewController:settingsVC animated:YES];
    } else {
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settingsVC];
        [self presentViewController:nav animated:YES completion:nil];
    }
}

@end
