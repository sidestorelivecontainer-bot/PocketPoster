#import "PocketPosterHomeViewController.h"
#import "BQCore.h"
#import "EscapeEngine.h"
#import "BQUI.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <WebKit/WebKit.h>
#import <objc/runtime.h>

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
    NSError *copyErr = nil;
    if (![fm copyItemAtPath:tempFile.path toPath:dstPath error:&copyErr]) {
        BQAlert(self, NSLocalizedString(@"Ошибка скачивания", nil), copyErr.localizedDescription ?: @"Не удалось сохранить файл.");
        return;
    }

    NSURL *localURL = [NSURL fileURLWithPath:dstPath];
    BQBusyView *busy = [BQBusyView showInView:self.view text:NSLocalizedString(@"Установка Tendies обоев...", nil)];
    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        int installedCount = 0;
        NSString *err = nil;
        BOOL ok = BQApplyTendies(localURL, &installedCount, &err);
        if (ok) {
            BQOpenPosterBoard();
        }
        [fm removeItemAtPath:dstPath error:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (ok) {
                BQConfirm(self,
                          NSLocalizedString(@"Готово", nil),
                          [NSString stringWithFormat:NSLocalizedString(@"Установлено обоев: %d. Выполнить респринг для обновления PosterBoard?", nil), installedCount],
                          ^{
                    BQRespring();
                });
            } else {
                BQAlert(self, NSLocalizedString(@"Ошибка установки", nil), err ?: NSLocalizedString(@"Не удалось применить скачанный архив.", nil));
            }
        });
    });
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
    BQAlert(self, NSLocalizedString(@"Ошибка загрузки", nil), error.localizedDescription ?: @"Не удалось скачать файл с cowabun.ga.");
}

@end

@interface PocketPosterHomeViewController () <UIDocumentPickerDelegate>
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIButton *compassButton;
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

    self.compassButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.compassButton.translatesAutoresizingMaskIntoConstraints = NO;
    UIImageSymbolConfiguration *topIconCfg = [UIImageSymbolConfiguration configurationWithPointSize:25 weight:UIImageSymbolWeightRegular];
    [self.compassButton setImage:[UIImage systemImageNamed:@"safari" withConfiguration:topIconCfg] forState:UIControlStateNormal];
    self.compassButton.tintColor = appleBlue;
    [self.compassButton addTarget:self action:@selector(didTapCompass) forControlEvents:UIControlEventTouchUpInside];
    [self.contentView addSubview:self.compassButton];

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
    [NSLayoutConstraint activateConstraints:@[
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],

        [self.contentView.topAnchor constraintEqualToAnchor:self.scrollView.topAnchor],
        [self.contentView.leadingAnchor constraintEqualToAnchor:self.scrollView.leadingAnchor],
        [self.contentView.trailingAnchor constraintEqualToAnchor:self.scrollView.trailingAnchor],
        [self.contentView.bottomAnchor constraintEqualToAnchor:self.scrollView.bottomAnchor],
        [self.contentView.widthAnchor constraintEqualToAnchor:self.scrollView.widthAnchor],

        [self.compassButton.topAnchor constraintEqualToAnchor:safe.topAnchor constant:8],
        [self.compassButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.compassButton.widthAnchor constraintEqualToConstant:36],
        [self.compassButton.heightAnchor constraintEqualToConstant:36],

        [self.gearButton.centerYAnchor constraintEqualToAnchor:self.compassButton.centerYAnchor],
        [self.gearButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.gearButton.widthAnchor constraintEqualToConstant:36],
        [self.gearButton.heightAnchor constraintEqualToConstant:36],

        [self.titleLabel.topAnchor constraintEqualToAnchor:self.compassButton.bottomAnchor constant:16],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [infoIcon.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:24],
        [infoIcon.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:36],
        [infoIcon.widthAnchor constraintEqualToConstant:16],
        [infoIcon.heightAnchor constraintEqualToConstant:16],

        [self.versionLabel.centerYAnchor constraintEqualToAnchor:infoIcon.centerYAnchor],
        [self.versionLabel.leadingAnchor constraintEqualToAnchor:infoIcon.trailingAnchor constant:12],
        [self.versionLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [self.selectTendiesButton.topAnchor constraintEqualToAnchor:infoIcon.bottomAnchor constant:20],
        [self.selectTendiesButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.selectTendiesButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.selectTendiesButton.heightAnchor constraintEqualToConstant:66],

        [wrenchIcon.topAnchor constraintEqualToAnchor:self.selectTendiesButton.bottomAnchor constant:32],
        [wrenchIcon.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:36],
        [wrenchIcon.widthAnchor constraintEqualToConstant:16],
        [wrenchIcon.heightAnchor constraintEqualToConstant:16],

        [self.actionsHeaderLabel.centerYAnchor constraintEqualToAnchor:wrenchIcon.centerYAnchor],
        [self.actionsHeaderLabel.leadingAnchor constraintEqualToAnchor:wrenchIcon.trailingAnchor constant:12],
        [self.actionsHeaderLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],

        [self.resetCollectionsButton.topAnchor constraintEqualToAnchor:wrenchIcon.bottomAnchor constant:16],
        [self.resetCollectionsButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [self.resetCollectionsButton.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
        [self.resetCollectionsButton.heightAnchor constraintEqualToConstant:66],
        [self.resetCollectionsButton.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-28]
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
    NSMutableArray<UTType *> *types = [NSMutableArray arrayWithObject:UTTypeZIP];
    UTType *tendiesType = [UTType importedTypeWithIdentifier:@"com.pocketposter.tendies" conformingToType:UTTypeZIP];
    if (tendiesType) [types addObject:tendiesType];

    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;

    BQBusyView *busy = [BQBusyView showInView:self.view text:NSLocalizedString(@"Установка Tendies обоев...", nil)];
    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        int installedCount = 0;
        NSString *err = nil;
        BOOL ok = BQApplyTendies(url, &installedCount, &err);
        if (ok) {
            BQOpenPosterBoard();
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (ok) {
                BQConfirm(self,
                          NSLocalizedString(@"Готово", nil),
                          [NSString stringWithFormat:NSLocalizedString(@"Установлено обоев: %d. Выполнить респринг для обновления PosterBoard?", nil), installedCount],
                          ^{
                    BQRespring();
                });
            } else {
                BQAlert(self, NSLocalizedString(@"Ошибка установки", nil), err ?: NSLocalizedString(@"Не удалось применить архив Tendies.", nil));
            }
        });
    });
}

- (void)didTapResetCollections {
    BQConfirm(self,
              NSLocalizedString(@"Сбросить коллекции", nil),
              NSLocalizedString(@"Очистить коллекции PosterBoard и сбросить обои?", nil),
              ^{
        BQBusyView *busy = [BQBusyView showInView:self.view text:NSLocalizedString(@"Сброс коллекций...", nil)];
        dispatch_async(BQWorkQueue(), ^{
            BQCoreInit();
            NSString *err = nil;
            BOOL ok = BQResetPosterBoard(&err);
            dispatch_async(dispatch_get_main_queue(), ^{
                [busy hide];
                if (ok) {
                    BQAlert(self, NSLocalizedString(@"Сброшено", nil), NSLocalizedString(@"Коллекции PosterBoard успешно очищены.", nil));
                } else {
                    BQAlert(self, NSLocalizedString(@"Ошибка сброса", nil), err ?: NSLocalizedString(@"Не удалось сбросить коллекции.", nil));
                }
            });
        });
    });
}

- (void)didTapCompass {
    if (self.tabBarController && self.tabBarController.viewControllers.count > 2) {
        self.tabBarController.selectedIndex = 2;
        return;
    }
    PocketPosterExploreViewController *explore = [[PocketPosterExploreViewController alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:explore];
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)didTapGear {
    NSString *logPath = BQLogPath();
    NSString *logText = [NSString stringWithContentsOfFile:logPath encoding:NSUTF8StringEncoding error:nil] ?: @"(пусто)";
    NSString *tail = logText.length > 1500 ? [logText substringFromIndex:logText.length - 1500] : logText;
    BQAlert(self, @"BQCore Log", tail);
}

@end
