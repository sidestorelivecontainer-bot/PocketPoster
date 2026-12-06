#import "RootTabBarController.h"
#import "PocketPosterHomeViewController.h"
#import "BQUI.h"
#import <WebKit/WebKit.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

static NSString * const kPPWelcomeShownKey = @"PPWelcomePresentationShown";

@interface PocketPosterExploreViewController : UIViewController <WKNavigationDelegate, WKDownloadDelegate>
@end

@interface PocketPosterVideoViewController : UIViewController <PHPickerViewControllerDelegate, UIDocumentPickerDelegate>
@end

@interface PPWelcomeSheetViewController : UIViewController
@end

@implementation PPWelcomeSheetViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];

    UILabel *badge = [[UILabel alloc] init];
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.text = NSLocalizedString(@"ДОБРО ПОЖАЛОВАТЬ В", nil);
    badge.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    badge.textColor = appleBlue;
    badge.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:badge];

    UILabel *title = [[UILabel alloc] init];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"Pocket Poster";
    title.font = [UIFont systemFontOfSize:34 weight:UIFontWeightBold];
    title.textColor = [UIColor blackColor];
    title.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:title];

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    subtitle.text = NSLocalizedString(@"Быстрая установка обоев и видео без лишних шагов.", nil);
    subtitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    subtitle.textColor = [UIColor secondaryLabelColor];
    subtitle.numberOfLines = 0;
    subtitle.textAlignment = NSTextAlignmentCenter;
    [self.view addSubview:subtitle];

    NSArray<NSDictionary *> *items = @[
        @{
            @"icon": @"doc.badge.plus",
            @"tint": [UIColor colorWithRed:0.15 green:0.68 blue:0.32 alpha:1.0],
            @"title": NSLocalizedString(@"Архивы .tendies / .zip", nil),
            @"desc": NSLocalizedString(@"Выбирай готовые пакеты на главной и применяй сразу.", nil)
        },
        @{
            @"icon": @"camera.fill",
            @"tint": appleBlue,
            @"title": NSLocalizedString(@"Своё видео", nil),
            @"desc": NSLocalizedString(@"Импортируй ролики из галереи или Файлов во вкладке «Видео».", nil)
        },
        @{
            @"icon": @"safari.fill",
            @"tint": [UIColor colorWithRed:0.92 green:0.45 blue:0.10 alpha:1.0],
            @"title": NSLocalizedString(@"Каталог обоев", nil),
            @"desc": NSLocalizedString(@"Скачивай паки во вкладке «Исследуйте» с автоприменением.", nil)
        }
    ];

    UIStackView *listStack = [[UIStackView alloc] init];
    listStack.translatesAutoresizingMaskIntoConstraints = NO;
    listStack.axis = UILayoutConstraintAxisVertical;
    listStack.spacing = 12;
    [self.view addSubview:listStack];

    for (NSDictionary *item in items) {
        UIView *card = [[UIView alloc] init];
        card.translatesAutoresizingMaskIntoConstraints = NO;
        card.backgroundColor = [UIColor whiteColor];
        card.layer.cornerRadius = 14;
        card.layer.borderWidth = 1.0;
        card.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.06].CGColor;

        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightSemibold];
        UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:item[@"icon"] withConfiguration:cfg]];
        iv.translatesAutoresizingMaskIntoConstraints = NO;
        iv.tintColor = item[@"tint"];
        iv.contentMode = UIViewContentModeScaleAspectFit;

        UILabel *tLbl = [[UILabel alloc] init];
        tLbl.translatesAutoresizingMaskIntoConstraints = NO;
        tLbl.text = item[@"title"];
        tLbl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        tLbl.textColor = [UIColor blackColor];

        UILabel *dLbl = [[UILabel alloc] init];
        dLbl.translatesAutoresizingMaskIntoConstraints = NO;
        dLbl.text = item[@"desc"];
        dLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        dLbl.textColor = [UIColor secondaryLabelColor];
        dLbl.numberOfLines = 0;

        [card addSubview:iv];
        [card addSubview:tLbl];
        [card addSubview:dLbl];

        [NSLayoutConstraint activateConstraints:@[
            [iv.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],
            [iv.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [iv.widthAnchor constraintEqualToConstant:26],
            [iv.heightAnchor constraintEqualToConstant:26],

            [tLbl.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
            [tLbl.leadingAnchor constraintEqualToAnchor:iv.trailingAnchor constant:12],
            [tLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],

            [dLbl.topAnchor constraintEqualToAnchor:tLbl.bottomAnchor constant:2],
            [dLbl.leadingAnchor constraintEqualToAnchor:iv.trailingAnchor constant:12],
            [dLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],
            [dLbl.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12]
        ]];

        [listStack addArrangedSubview:card];
    }

    UIButton *startBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    startBtn.translatesAutoresizingMaskIntoConstraints = NO;
    startBtn.backgroundColor = appleBlue;
    startBtn.tintColor = [UIColor whiteColor];
    startBtn.layer.cornerRadius = 14;
    [startBtn setTitle:NSLocalizedString(@"Продолжить", nil) forState:UIControlStateNormal];
    startBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [startBtn addTarget:self action:@selector(didTapContinue) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:startBtn];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [badge.topAnchor constraintEqualToAnchor:safe.topAnchor constant:24],
        [badge.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [badge.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],

        [title.topAnchor constraintEqualToAnchor:badge.bottomAnchor constant:4],
        [title.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [title.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-20],

        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:8],
        [subtitle.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [subtitle.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],

        [listStack.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:24],
        [listStack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [listStack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [startBtn.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [startBtn.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [startBtn.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-18],
        [startBtn.heightAnchor constraintEqualToConstant:52]
    ]];
}

- (void)didTapContinue {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:kPPWelcomeShownKey];
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

@interface RootTabBarController ()
@property (nonatomic, strong) UIView *flatDockView;
@property (nonatomic, strong) NSArray<UIButton *> *dockButtons;
@property (nonatomic, assign) BOOL didCheckWelcome;
@end

@implementation RootTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];

    UIColor *flatBg = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    self.view.backgroundColor = flatBg;

    // Скрываем системный TabBar, чтобы убрать эффект жидкого стекла на iOS 26/27
    self.tabBar.hidden = YES;

    if (@available(iOS 18.0, *)) {
        self.traitOverrides.horizontalSizeClass = UIUserInterfaceSizeClassCompact;
    }

    PocketPosterHomeViewController *homeVC = [[PocketPosterHomeViewController alloc] init];
    homeVC.title = NSLocalizedString(@"Главная", nil);
    UINavigationController *homeNav = [[UINavigationController alloc] initWithRootViewController:homeVC];

    PocketPosterVideoViewController *videoVC = [[PocketPosterVideoViewController alloc] init];
    videoVC.title = NSLocalizedString(@"Видео", nil);
    UINavigationController *videoNav = [[UINavigationController alloc] initWithRootViewController:videoVC];

    PocketPosterExploreViewController *exploreVC = [[PocketPosterExploreViewController alloc] init];
    exploreVC.title = NSLocalizedString(@"Исследуйте", nil);
    UINavigationController *exploreNav = [[UINavigationController alloc] initWithRootViewController:exploreVC];

    self.viewControllers = @[homeNav, videoNav, exploreNav];
    self.selectedIndex = 0;

    [self buildFlatBottomDock];
    [self refreshDockSelection];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!self.didCheckWelcome) {
        self.didCheckWelcome = YES;
        if (![[NSUserDefaults standardUserDefaults] boolForKey:kPPWelcomeShownKey]) {
            [self presentWelcomePresentation];
        }
    }
}

- (void)presentWelcomePresentation {
    if (self.presentedViewController) return;
    PPWelcomeSheetViewController *welcome = [[PPWelcomeSheetViewController alloc] init];
    welcome.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:welcome animated:YES completion:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.tabBar.hidden = YES;
}

- (void)buildFlatBottomDock {
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    UIColor *inactiveGray = [UIColor colorWithRed:0.56 green:0.56 blue:0.59 alpha:1.0];

    UIView *dock = [[UIView alloc] init];
    dock.translatesAutoresizingMaskIntoConstraints = NO;
    dock.backgroundColor = [UIColor colorWithRed:0.985 green:0.986 blue:0.990 alpha:1.0];
    [self.view addSubview:dock];
    self.flatDockView = dock;

    UIView *topHairline = [[UIView alloc] init];
    topHairline.translatesAutoresizingMaskIntoConstraints = NO;
    topHairline.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.08];
    [dock addSubview:topHairline];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.distribution = UIStackViewDistributionFillEqually;
    stack.alignment = UIStackViewAlignmentCenter;
    [dock addSubview:stack];

    NSArray<NSString *> *titles = @[
        NSLocalizedString(@"Главная", nil),
        NSLocalizedString(@"Видео", nil),
        NSLocalizedString(@"Исследуйте", nil)
    ];
    NSArray<NSString *> *icons = @[@"house.fill", @"camera.fill", @"safari.fill"];

    NSMutableArray<UIButton *> *buttons = [NSMutableArray arrayWithCapacity:3];
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.translatesAutoresizingMaskIntoConstraints = NO;
        btn.tag = i;
        btn.backgroundColor = [UIColor clearColor];

        UIStackView *vStack = [[UIStackView alloc] init];
        vStack.translatesAutoresizingMaskIntoConstraints = NO;
        vStack.axis = UILayoutConstraintAxisVertical;
        vStack.alignment = UIStackViewAlignmentCenter;
        vStack.spacing = 4;
        vStack.userInteractionEnabled = NO;

        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:21 weight:UIImageSymbolWeightMedium];
        UIImageView *iv = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:icons[i] withConfiguration:cfg]];
        iv.translatesAutoresizingMaskIntoConstraints = NO;
        iv.tintColor = (i == 0) ? appleBlue : inactiveGray;
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.tag = 100;

        UILabel *lbl = [[UILabel alloc] init];
        lbl.translatesAutoresizingMaskIntoConstraints = NO;
        lbl.text = titles[i];
        lbl.font = [UIFont systemFontOfSize:11 weight:(i == 0 ? UIFontWeightSemibold : UIFontWeightRegular)];
        lbl.textColor = (i == 0) ? appleBlue : inactiveGray;
        lbl.tag = 200;

        [vStack addArrangedSubview:iv];
        [vStack addArrangedSubview:lbl];
        [btn addSubview:vStack];

        [NSLayoutConstraint activateConstraints:@[
            [vStack.centerXAnchor constraintEqualToAnchor:btn.centerXAnchor],
            [vStack.centerYAnchor constraintEqualToAnchor:btn.centerYAnchor],
            [iv.widthAnchor constraintEqualToConstant:24],
            [iv.heightAnchor constraintEqualToConstant:22]
        ]];

        [btn addTarget:self action:@selector(didTapDockButton:) forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:btn];
        [buttons addObject:btn];
    }

    self.dockButtons = [buttons copy];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [dock.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [dock.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [dock.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [dock.topAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-54],

        [topHairline.topAnchor constraintEqualToAnchor:dock.topAnchor],
        [topHairline.leadingAnchor constraintEqualToAnchor:dock.leadingAnchor],
        [topHairline.trailingAnchor constraintEqualToAnchor:dock.trailingAnchor],
        [topHairline.heightAnchor constraintEqualToConstant:0.5],

        [stack.topAnchor constraintEqualToAnchor:topHairline.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:dock.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:dock.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor]
    ]];

    self.additionalSafeAreaInsets = UIEdgeInsetsMake(0, 0, 54, 0);
}

- (void)didTapDockButton:(UIButton *)sender {
    self.selectedIndex = sender.tag;
    [self refreshDockSelection];
}

- (void)refreshDockSelection {
    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    UIColor *inactiveGray = [UIColor colorWithRed:0.56 green:0.56 blue:0.59 alpha:1.0];

    for (UIButton *btn in self.dockButtons) {
        BOOL active = (btn.tag == (NSInteger)self.selectedIndex);
        UIImageView *iv = [btn viewWithTag:100];
        UILabel *lbl = [btn viewWithTag:200];
        iv.tintColor = active ? appleBlue : inactiveGray;
        lbl.textColor = active ? appleBlue : inactiveGray;
        lbl.font = [UIFont systemFontOfSize:11 weight:(active ? UIFontWeightSemibold : UIFontWeightRegular)];
    }
}

@end
