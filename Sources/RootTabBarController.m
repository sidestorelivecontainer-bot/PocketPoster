#import "RootTabBarController.h"
#import "PocketPosterHomeViewController.h"
#import "BQUI.h"

@implementation RootTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];

    UIColor *flatBg = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];
    self.view.backgroundColor = flatBg;

    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];

    // Плоский непрозрачный TabBar без "жидкого стекла" (Liquid Glass / glass effect)
    UITabBarAppearance *appearance = [[UITabBarAppearance alloc] init];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = [UIColor whiteColor];
    appearance.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.12];

    NSDictionary *normalAttrs = @{
        NSForegroundColorAttributeName: [UIColor systemGrayColor],
        NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightMedium]
    };
    NSDictionary *selectedAttrs = @{
        NSForegroundColorAttributeName: appleBlue,
        NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold]
    };

    appearance.stackedLayoutAppearance.normal.iconColor = [UIColor systemGrayColor];
    appearance.stackedLayoutAppearance.normal.titleTextAttributes = normalAttrs;
    appearance.stackedLayoutAppearance.selected.iconColor = appleBlue;
    appearance.stackedLayoutAppearance.selected.titleTextAttributes = selectedAttrs;

    appearance.inlineLayoutAppearance.normal.iconColor = [UIColor systemGrayColor];
    appearance.inlineLayoutAppearance.normal.titleTextAttributes = normalAttrs;
    appearance.inlineLayoutAppearance.selected.iconColor = appleBlue;
    appearance.inlineLayoutAppearance.selected.titleTextAttributes = selectedAttrs;

    appearance.compactInlineLayoutAppearance.normal.iconColor = [UIColor systemGrayColor];
    appearance.compactInlineLayoutAppearance.normal.titleTextAttributes = normalAttrs;
    appearance.compactInlineLayoutAppearance.selected.iconColor = appleBlue;
    appearance.compactInlineLayoutAppearance.selected.titleTextAttributes = selectedAttrs;

    self.tabBar.standardAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        self.tabBar.scrollEdgeAppearance = appearance;
    }
    self.tabBar.translucent = NO;
    self.tabBar.barStyle = UIBarStyleDefault;
    self.tabBar.tintColor = appleBlue;
    self.tabBar.unselectedItemTintColor = [UIColor systemGrayColor];

    if (@available(iOS 18.0, *)) {
        self.traitOverrides.horizontalSizeClass = UIUserInterfaceSizeClassCompact;
    }

    UINavigationController *(^wrapNav)(UIViewController *, NSString *, NSString *, NSString *) =
        ^UINavigationController *(UIViewController *root, NSString *title, NSString *normalIcon, NSString *selectedIcon) {
            root.title = title;
            UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:root];
            nav.tabBarItem = [[UITabBarItem alloc] initWithTitle:title
                                                           image:[UIImage systemImageNamed:normalIcon]
                                                   selectedImage:[UIImage systemImageNamed:selectedIcon]];
            return nav;
        };

    PocketPosterHomeViewController *homeVC = [[PocketPosterHomeViewController alloc] init];
    UIViewController *videoVC = [[UIViewController alloc] init];
    videoVC.view.backgroundColor = flatBg;

    UIViewController *exploreVC = [[UIViewController alloc] init];
    exploreVC.view.backgroundColor = flatBg;

    self.viewControllers = @[
        wrapNav(homeVC, NSLocalizedString(@"Главная", nil), @"house", @"house.fill"),
        wrapNav(videoVC, NSLocalizedString(@"Видео", nil), @"camera", @"camera.fill"),
        wrapNav(exploreVC, NSLocalizedString(@"Исследуйте", nil), @"safari", @"safari.fill")
    ];

    self.selectedIndex = 0;
}

@end
