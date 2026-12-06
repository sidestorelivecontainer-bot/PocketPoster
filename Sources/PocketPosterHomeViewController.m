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

        // Сохраняем копию в Documents/PocketPosterImports на случай, если контейнера PosterBoard нет в песочнице SideStore
        NSString *savedName = nil;
        if (!ok && [err containsString:@"PosterBoard container not found"]) {
            NSFileManager *fm = [NSFileManager defaultManager];
            NSURL *docsURL = [[fm URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
            NSURL *importsDir = [docsURL URLByAppendingPathComponent:@"PocketPosterImports" isDirectory:YES];
            [fm createDirectoryAtURL:importsDir withIntermediateDirectories:YES attributes:nil error:nil];

            NSString *baseName = fileURL.lastPathComponent.length ? fileURL.lastPathComponent : @"wallpaper.tendies";
            NSURL *dstURL = [importsDir URLByAppendingPathComponent:baseName];
            [fm removeItemAtURL:dstURL error:nil];
            if ([fm copyItemAtURL:fileURL toURL:dstURL error:nil]) {
                savedName = baseName;
            }
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            [busy hide];
            if (!ok) {
                if (savedName.length) {
                    NSString *msg = [NSString stringWithFormat:
                        NSLocalizedString(@"Контейнер PosterBoard недоступен в песочнице SideStore.\nФайл сохранён в папке PocketPosterImports: %@", nil),
                        savedName];
                    BQAlert(hostVC, NSLocalizedString(@"Сохранено", nil), msg);
                } else {
                    BQAlert(hostVC,
                            NSLocalizedString(@"Ошибка применения", nil),
                            err ?: NSLocalizedString(@"Не удалось применить файл.", nil));
                }
            }
        });
    });
}
