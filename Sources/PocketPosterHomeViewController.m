#import "PocketPosterHomeViewController.h"
#import "RootTabBarController.h"
#import "BQCore.h"
#import "EscapeEngine.h"
#import "BQUI.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <WebKit/WebKit.h>
#import <PhotosUI/PhotosUI.h>
#import <objc/runtime.h>

static NSString * const kPPFirstLaunchGuideShownKey = @"PPFirstLaunchGuideShown";

static void PPApplyWallpaperPackageAtURL(UIViewController *hostVC, NSURL *fileURL) {
    if (!fileURL || !hostVC) return;

    BQBusyView *busy = [BQBusyView showInView:hostVC.view text:NSLocalizedString(@"Применение обоев...", nil)];
    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        int installedCount = 0;
        NSString *err = nil;
        BOOL ok = BQApplyTendies(fileURL, &installedCount, &err);
        if (ok) {
            BQOpenPosterBoard();
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (!ok) {
                BQAlert(hostVC,
                        NSLocalizedString(@"Ошибка применения", nil),
                        err ?: NSLocalizedString(@"Не удалось применить файл.", nil));
            }
        });
    });
}

#pragma mark - Вкладка «Видео»

@interface PocketPosterVideoViewController : UIViewController <PHPickerViewControllerDelegate, UIDocumentPickerDelegate>
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation PocketPosterVideoViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationController.navigationBarHidden = YES;

    UIColor *flatBg = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    self.view.backgroundColor = flatBg;

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    titleLbl.text = NSLocalizedString(@"Видео", nil);
    titleLbl.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
    titleLbl.textColor = [UIColor blackColor];
    [self.view addSubview:titleLbl];

    UIButton *galleryBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    galleryBtn.translatesAutoresizingMaskIntoConstraints = NO;
    galleryBtn.backgroundColor = appleBlue;
    galleryBtn.tintColor = [UIColor whiteColor];
    galleryBtn.layer.cornerRadius = 12;
    [galleryBtn setTitle:NSLocalizedString(@"Выбрать видео из галереи", nil) forState:UIControlStateNormal];
    galleryBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [galleryBtn addTarget:self action:@selector(didTapPickFromGallery) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:galleryBtn];

    UIButton *filesBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    filesBtn.translatesAutoresizingMaskIntoConstraints = NO;
    filesBtn.backgroundColor = [UIColor whiteColor];
    filesBtn.tintColor = [UIColor blackColor];
    filesBtn.layer.cornerRadius = 12;
    filesBtn.layer.borderWidth = 1.0;
    filesBtn.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.08].CGColor;
    [filesBtn setTitle:NSLocalizedString(@"Выбрать видео из Файлов", nil) forState:UIControlStateNormal];
    filesBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [filesBtn addTarget:self action:@selector(didTapPickFromFiles) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:filesBtn];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.text = NSLocalizedString(@"Выберите видео (MP4 / MOV) для применения.", nil);
    self.statusLabel.textColor = [UIColor secondaryLabelColor];
    self.statusLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:self.statusLabel];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [titleLbl.topAnchor constraintEqualToAnchor:safe.topAnchor constant:16],
        [titleLbl.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [titleLbl.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [galleryBtn.topAnchor constraintEqualToAnchor:titleLbl.bottomAnchor constant:28],
        [galleryBtn.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [galleryBtn.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [galleryBtn.heightAnchor constraintEqualToConstant:52],

        [filesBtn.topAnchor constraintEqualToAnchor:galleryBtn.bottomAnchor constant:12],
        [filesBtn.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [filesBtn.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [filesBtn.heightAnchor constraintEqualToConstant:52],

        [self.statusLabel.topAnchor constraintEqualToAnchor:filesBtn.bottomAnchor constant:20],
        [self.statusLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [self.statusLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20]
    ]];
}

- (void)didTapPickFromGallery {
    PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] init];
    cfg.filter = [PHPickerFilter videosFilter];
    cfg.selectionLimit = 1;
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:cfg];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)didTapPickFromFiles {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeMovie, UTTypeVideo] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    NSItemProvider *provider = results.firstObject.itemProvider;
    if (!provider) return;

    NSString *typeID = UTTypeMovie.identifier;
    if ([provider hasItemConformingToTypeIdentifier:typeID]) {
        __weak typeof(self) weakSelf = self;
        [provider loadFileRepresentationForTypeIdentifier:typeID completionHandler:^(NSURL * _Nullable url, NSError * _Nullable error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                __strong typeof(weakSelf) strongSelf = weakSelf;
                if (!strongSelf) return;
                if (error || !url) {
                    BQAlert(strongSelf, NSLocalizedString(@"Ошибка видео", nil), error.localizedDescription ?: @"Не удалось получить видео.");
                    return;
                }
                NSString *ext = url.pathExtension.length ? url.pathExtension : @"mp4";
                NSString *tmpPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
                                     [NSString stringWithFormat:@"video-%@.%@", NSUUID.UUID.UUIDString, ext]];
                NSFileManager *fm = [NSFileManager defaultManager];
                [fm removeItemAtPath:tmpPath error:nil];
                if ([fm copyItemAtPath:url.path toPath:tmpPath error:nil]) {
                    strongSelf.statusLabel.text = [NSString stringWithFormat:NSLocalizedString(@"Выбрано: %@", nil), url.lastPathComponent];
                    PPApplyWallpaperPackageAtURL(strongSelf, [NSURL fileURLWithPath:tmpPath]);
                }
            });
        }];
    }
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) return;
    self.statusLabel.text = [NSString stringWithFormat:NSLocalizedString(@"Выбрано: %@", nil), url.lastPathComponent];
    PPApplyWallpaperPackageAtURL(self, url);
}

@end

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

#pragma mark - Настройки (только блок ДЕЙСТВИЯ + кнопка Info)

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

        [gearHeaderIcon.topAnchor constraintEqualToAnchor:backBtn.bottomAnchor constant:24],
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
        [replayBtn.heightAnchor constraintEqualToConstant:58],

        [sep1.topAnchor constraintEqualToAnchor:replayBtn.bottomAnchor],
        [sep1.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [sep1.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [sep1.heightAnchor constraintEqualToConstant:1.0],

        [clearCacheBtn.topAnchor constraintEqualToAnchor:sep1.bottomAnchor],
        [clearCacheBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [clearCacheBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [clearCacheBtn.heightAnchor constraintEqualToConstant:52],

        [sep2.topAnchor constraintEqualToAnchor:clearCacheBtn.bottomAnchor],
        [sep2.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [sep2.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [sep2.heightAnchor constraintEqualToConstant:1.0],

        [resetCarPlayBtn.topAnchor constraintEqualToAnchor:sep2.bottomAnchor],
        [resetCarPlayBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [resetCarPlayBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [resetCarPlayBtn.heightAnchor constraintEqualToConstant:58],
        [resetCarPlayBtn.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],

        [infoBtn.topAnchor constraintEqualToAnchor:card.bottomAnchor constant:20],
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
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:kPPFirstLaunchGuideShownKey];
    if ([self.tabBarController isKindOfClass:[RootTabBarController class]]) {
        RootTabBarController *root = (RootTabBarController *)self.tabBarController;
        root.selectedIndex = 0;
        [root refreshDockSelection];
    }
    [self didTapBack];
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
    NSString *infoText = NSLocalizedString(
        @"Pocket Poster\n\n"
        @"Функции:\n"
        @"• Импорт и применение .tendies обоев\n"
        @"• Импорт и применение видео\n"
        @"• Каталог обоев cowabun.ga/wallpapers\n"
        @"• Сброс коллекций и обоев CarPlay",
        nil
    );
    BQAlert(self, NSLocalizedString(@"Info", nil), infoText);
}

@end

#pragma mark - Главный экран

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
@property (nonatomic, strong) UIView *onboardingBannerView;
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

    [self buildOnboardingBannerIfNeeded];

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
    UIView *anchorBelowVersion = self.onboardingBannerView ?: self.versionLabel;

    NSMutableArray<NSLayoutConstraint *> *constraints = [NSMutableArray arrayWithArray:@[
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
        [self.versionLabel.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16]
    ]];

    if (self.onboardingBannerView) {
        [constraints addObjectsFromArray:@[
            [self.onboardingBannerView.topAnchor constraintEqualToAnchor:self.versionLabel.bottomAnchor constant:16],
            [self.onboardingBannerView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
            [self.onboardingBannerView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16]
        ]];
    }

    [constraints addObjectsFromArray:@[
        [self.selectTendiesButton.topAnchor constraintEqualToAnchor:anchorBelowVersion.bottomAnchor constant:18],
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

    [NSLayoutConstraint activateConstraints:constraints];

    dispatch_async(BQWorkQueue(), ^{
        BQCoreInit();
        [EscapeEngine probeSurface];
        [EscapeEngine posterBoardContainer];
    });
}

- (void)buildOnboardingBannerIfNeeded {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:kPPFirstLaunchGuideShownKey]) {
        return;
    }

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 14;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.06].CGColor;
    [self.contentView addSubview:card];
    self.onboardingBannerView = card;

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    titleLbl.text = NSLocalizedString(@"Как пользоваться", nil);
    titleLbl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
    titleLbl.textColor = [UIColor blackColor];
    [card addSubview:titleLbl];

    UILabel *bodyLbl = [[UILabel alloc] init];
    bodyLbl.translatesAutoresizingMaskIntoConstraints = NO;
    bodyLbl.text = NSLocalizedString(
        @"1. Выбери .tendies через «Выбрать Tendies» или скачай во вкладке «Исследуйте».\n"
        @"2. Обои применяются сразу без лишних окон.",
        nil
    );
    bodyLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    bodyLbl.textColor = [UIColor secondaryLabelColor];
    bodyLbl.numberOfLines = 0;
    [card addSubview:bodyLbl];

    UIButton *okBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    okBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [okBtn setTitle:NSLocalizedString(@"Понятно", nil) forState:UIControlStateNormal];
    okBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [okBtn addTarget:self action:@selector(didDismissOnboarding) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:okBtn];

    [NSLayoutConstraint activateConstraints:@[
        [titleLbl.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [titleLbl.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [titleLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],

        [bodyLbl.topAnchor constraintEqualToAnchor:titleLbl.bottomAnchor constant:6],
        [bodyLbl.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
        [bodyLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],

        [okBtn.topAnchor constraintEqualToAnchor:bodyLbl.bottomAnchor constant:6],
        [okBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
        [okBtn.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10]
    ]];
}

- (void)didDismissOnboarding {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kPPFirstLaunchGuideShownKey];
    [self.onboardingBannerView removeFromSuperview];
    self.onboardingBannerView = nil;
    [self.view setNeedsLayout];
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

- (void)didTapCompass {
    if ([self.tabBarController isKindOfClass:[RootTabBarController class]]) {
        RootTabBarController *root = (RootTabBarController *)self.tabBarController;
        root.selectedIndex = 2;
        [root refreshDockSelection];
    }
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
