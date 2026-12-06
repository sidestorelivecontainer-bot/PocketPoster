#import "RootTabBarController.h"
#import "PocketPosterHomeViewController.h"
#import "BQUI.h"

@implementation RootTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    UIColor *appleBlue = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    self.tabBar.tintColor = appleBlue;
    self.tabBar.unselectedItemTintColor = [UIColor systemGrayColor];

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
    videoVC.view.backgroundColor = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];

    UIViewController *exploreVC = [[UIViewController alloc] init];
    exploreVC.view.backgroundColor = [UIColor colorWithRed:0.965 green:0.969 blue:0.980 alpha:1.0];

    self.viewControllers = @[
        wrapNav(homeVC, NSLocalizedString(@"Главная", nil), @"house", @"house.fill"),
        wrapNav(videoVC, NSLocalizedString(@"Видео", nil), @"camera", @"camera.fill"),
        wrapNav(exploreVC, NSLocalizedString(@"Исследуйте", nil), @"safari", @"safari.fill")
    ];

    self.selectedIndex = 0;
}

@end
