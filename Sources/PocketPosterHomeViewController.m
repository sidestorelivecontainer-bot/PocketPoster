#import "PocketPosterHomeViewController.h"
#import "BQCore.h"
#import "EscapeEngine.h"
#import "BQUI.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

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

    // Контейнер по центру плашки: иконка и текст всегда ровно по центру без сдвига на разных экранах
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
    NSDictionary *probe = [EscapeEngine probeSurface];
    NSString *msg = [NSString stringWithFormat:@"Extension Issue: %@\nExtension Consume: %@\nGroup ID: %@\nGroup Root: %@",
                     probe[@"extension_issue"], probe[@"extension_consume"], probe[@"group_id"], probe[@"group_root"]];
    BQAlert(self, @"Escape Surface", msg);
}

- (void)didTapGear {
    NSString *logPath = BQLogPath();
    NSString *logText = [NSString stringWithContentsOfFile:logPath encoding:NSUTF8StringEncoding error:nil] ?: @"(пусто)";
    NSString *tail = logText.length > 1500 ? [logText substringFromIndex:logText.length - 1500] : logText;
    BQAlert(self, @"BQCore Log", tail);
}

@end
