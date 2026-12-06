#import "RootTabBarController.h"
#import "PocketPosterHomeViewController.h"
#import "BQUI.h"
#import <WebKit/WebKit.h>
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

@interface PocketPosterExploreViewController : UIViewController <WKNavigationDelegate, WKDownloadDelegate>
@end

@interface PocketPosterVideoViewController : UIViewController <PHPickerViewControllerDelegate, UIDocumentPickerDelegate>
@end

@interface RootTabBarController ()
@property (nonatomic, strong) UIView *flatDockView;
@property (nonatomic, strong) NSArray<UIButton *> *dockButtons;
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
