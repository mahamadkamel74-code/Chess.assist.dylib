#import <UIKit/UIKit.h>

@interface ChessOverlayController : NSObject
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UISwitch *autoPlaySwitch;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) NSTimer *engineTimer;
@property (nonatomic, assign) BOOL autoPlayEnabled;

+ (instancetype)sharedInstance;
- (void)attachToKeyWindow;
- (void)updateBestMoveHint:(NSString *)moveText;
@end

@implementation ChessOverlayController

+ (instancetype)sharedInstance {
    static ChessOverlayController *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[ChessOverlayController alloc] init];
    });
    return shared;
}

- (UIWindow *)findActiveWindow {
    for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive) {
            for (UIWindow *win in scene.windows) {
                if (win.isKeyWindow) {
                    return win;
                }
            }
            if (scene.windows.firstObject) {
                return scene.windows.firstObject;
            }
        }
    }
    return [UIApplication sharedApplication].keyWindow;
}

- (void)attachToKeyWindow {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *window = [self findActiveWindow];
        if (!window || self.panelView.superview == window) {
            return;
        }

        [self.panelView removeFromSuperview];

        CGFloat width = 250.0;
        CGFloat height = 112.0;
        CGFloat topMargin = 54.0;
        CGFloat leftMargin = (window.bounds.size.width - width) / 2.0;

        UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(leftMargin, topMargin, width, height)];
        panel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.82];
        panel.layer.cornerRadius = 14.0;
        panel.layer.borderWidth = 1.0;
        panel.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.2].CGColor;
        panel.layer.masksToBounds = YES;

        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, 140, 22)];
        titleLabel.text = @"Chess Assist";
        titleLabel.textColor = [UIColor whiteColor];
        titleLabel.font = [UIFont boldSystemFontOfSize:15.0];
        [panel addSubview:titleLabel];

        UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
        toggle.frame = CGRectMake(width - toggle.bounds.size.width - 14, 7, toggle.bounds.size.width, toggle.bounds.size.height);
        toggle.onTintColor = [UIColor systemGreenColor];
        [toggle addTarget:self action:@selector(autoPlayChanged:) forControlEvents:UIControlEventValueChanged];
        [panel addSubview:toggle];
        self.autoPlaySwitch = toggle;

        UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(14, 42, width - 28, 56)];
        hint.text = @"باشترین جووڵە: چاوەڕوانی تەختە...";
        hint.textColor = [UIColor systemYellowColor];
        hint.font = [UIFont systemFontOfSize:13.0 weight:semibold];
        hint.numberOfLines = 2;
        [panel addSubview:hint];
        self.hintLabel = hint;

        [window addSubview:panel];
        self.panelView = panel;
    });
}

- (void)autoPlayChanged:(UISwitch *)sender {
    self.autoPlayEnabled = sender.isOn;
    if (self.autoPlayEnabled) {
        [self updateBestMoveHint:@"Auto Play چالاک کرا — گەڕان بۆ باشترین جووڵە"];
        [self startLoop];
    } else {
        [self stopLoop];
        [self updateBestMoveHint:@"Auto Play ڕاگیرا — تەنها پێشنیاری جووڵە چالاکە"];
    }
}

- (void)startLoop {
    [self stopLoop];
    self.engineTimer = [NSTimer scheduledTimerWithTimeInterval:1.2
                                                      target:self
                                                    selector:@selector(tickEngine)
                                                    userInfo:nil
                                                     repeats:YES];
}

- (void)stopLoop {
    [self.engineTimer invalidate];
    self.engineTimer = nil;
}

- (void)tickEngine {
    // لێرەدا دەبێت دۆخی ڕاستەقینەی تەختە (FEN) لە یارییەکەوە وەربگیرێت
    // و بدرێتە بزوێنەری شەترەنج (وەک Stockfish) بۆ هەڵبژاردنی باشترین جووڵە.
    NSString *suggestedMove = [self computePlaceholderMove];
    [self updateBestMoveHint:[NSString stringWithFormat:@"پولەکە ببە بۆ: %@", suggestedMove]];

    if (self.autoPlayEnabled) {
        [self executeMoveInGame:suggestedMove];
    }
}

- (NSString *)computePlaceholderMove {
    // جێگەی بەستنەوەی بزوێنەری Stockfish یان Minimax لەسەر FENـی تەختەکە
    return @"e2 -> e4";
}

- (void)executeMoveInGame:(NSString *)moveString {
    // جێگەی ناردنی جووڵەکە بۆ کۆدی یارییەکە (hookکردنی میتۆدی جووڵە یان دەستکاریکردنی تەختە)
    NSLog(@"[ChessAssist] Executing move: %@", moveString);
}

- (void)updateBestMoveHint:(NSString *)moveText {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.hintLabel.text = moveText;
    });
}

@end

%hook UIApplication

- (void)applicationDidBecomeActive:(UIApplication *)application {
    %orig;
    [[ChessOverlayController sharedInstance] attachToKeyWindow];
}

%end

%ctor {
    @autoreleasepool {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [[ChessOverlayController sharedInstance] attachToKeyWindow];
        });
    }
}
