#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// LilIsla8
//
// On devices without a hardware Dynamic Island (e.g. iPhone 8 with
// VisibleIsland), SpringBoard's SystemAperture sets the expanded
// presentation's corner radius to half its height, so the expanded
// island becomes a capsule instead of the rounded rectangle seen on
// island hardware (where the radius is capped at about 44 pt).
//
// The compact presentation has the opposite problem: the curtain
// view behind the pill gets a corner radius of -11.33 pt (the
// negative of its y origin, a notch-device calculation gone wrong),
// which renders as square corners whenever nothing is playing.
//
// This tweak hooks -[CALayer setCornerRadius:] in SpringBoard and
// clamps the radius for the views that make up the aperture
// presentation: capped at the configured maximum when expanded, and
// raised to half the view height when negative. Clamping at set
// time, inside the layout flow, is essential: rewriting the radius
// from outside afterwards crashes SpringBoard (verified with Frida
// on iOS 16.7.11).

static NSString *const LIPrefsDomain = @"com.satoshiinu.lilisla8";
static NSString *const LIPrefsChangedNotification = @"com.satoshiinu.lilisla8/prefschanged";

static const CGFloat LIDefaultCapRadius = 44.0;
static const CGFloat LIMaxCapRadius = 80.0;

static BOOL LIEnabled = YES;
static BOOL LIFixExpanded = YES;
static BOOL LIFixSquareCompact = YES;
static CGFloat LICapRadius = LIDefaultCapRadius;

static NSDictionary *LILoadPrefsDictionary(void) {
    NSString *fileName = [LIPrefsDomain stringByAppendingPathExtension:@"plist"];
    NSArray<NSString *> *paths = @[
        [@"/var/jb/var/mobile/Library/Preferences" stringByAppendingPathComponent:fileName],
        [@"/var/mobile/Library/Preferences" stringByAppendingPathComponent:fileName],
    ];
    NSMutableDictionary *merged = [NSMutableDictionary dictionary];
    for (NSString *path in paths) {
        NSDictionary *fromFile = [NSDictionary dictionaryWithContentsOfFile:path];
        if (fromFile.count > 0) {
            [merged addEntriesFromDictionary:fromFile];
            break;
        }
    }
    NSDictionary *fromSuite = [[[NSUserDefaults alloc] initWithSuiteName:LIPrefsDomain] dictionaryRepresentation];
    [merged addEntriesFromDictionary:fromSuite];
    return merged;
}

static void LIReloadPrefs(void) {
    NSDictionary *prefs = LILoadPrefsDictionary();

    NSNumber *enabled = prefs[@"enabled"];
    LIEnabled = enabled ? enabled.boolValue : YES;

    NSNumber *fixExpanded = prefs[@"fixExpanded"];
    LIFixExpanded = fixExpanded ? fixExpanded.boolValue : YES;

    NSNumber *fixSquareCompact = prefs[@"fixSquareCompact"];
    LIFixSquareCompact = fixSquareCompact ? fixSquareCompact.boolValue : YES;

    NSNumber *cap = prefs[@"capRadius"];
    CGFloat value = cap ? (CGFloat)cap.doubleValue : LIDefaultCapRadius;
    LICapRadius = MIN(MAX(value, 0.0), LIMaxCapRadius);
}

static void LIPrefsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    LIReloadPrefs();
}

// Views that make up the expanded SystemAperture presentation, as
// observed on iOS 16.7.11: the container, its content view, the
// backdrop/keyline views and the gain map views all receive a corner
// radius of half the presentation height.
static BOOL LIIsApertureClassName(NSString *className) {
    static NSSet<NSString *> *classNames = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        classNames = [NSSet setWithArray:@[
            @"SBSystemApertureContainerView",
            @"_SBSystemApertureContainerViewContentView",
            @"_UILumaTrackingBackdropView",
            @"_SBAdaptiveKeyLineBackdropView",
            @"_SBSystemApertureGainMapView",
            @"_SBGainMapView",
            @"_SBSystemApertureMagiciansCurtainView",
        ]];
    });
    return [classNames containsObject:className];
}

// Plain UIViews inside the aperture hierarchy also carry the large
// radius. They are only clamped when they actually live under an
// SBSystemApertureWindow, so unrelated SpringBoard UI is untouched.
static BOOL LIIsInApertureWindow(UIView *view) {
    for (UIView *current = view; current != nil; current = current.superview) {
        if ([NSStringFromClass([current class]) containsString:@"SystemApertureWindow"]) {
            return YES;
        }
    }
    return NO;
}

@interface _SBSystemApertureMagiciansCurtainView : UIView
@end

%group LilIsla8

%hook CALayer

- (void)setCornerRadius:(CGFloat)radius {
    if (LIEnabled && LIFixExpanded && radius > LICapRadius) {
        id delegate = self.delegate;
        if ([delegate isKindOfClass:[UIView class]]) {
            UIView *view = (UIView *)delegate;
            if (LIIsApertureClassName(NSStringFromClass([view class])) ||
                ([view isMemberOfClass:[UIView class]] && LIIsInApertureWindow(view))) {
                radius = LICapRadius;
            }
        }
    }
    %orig(radius);
}

%end

// The curtain ("shitaji") behind the compact pill keeps a negative
// corner radius (-11.33) on non-notch devices and renders as a
// square. Hiding it while compact leaves the container/gain-map
// pill (radius 18.33) as the visible shape. Expanded presentations
// keep the curtain.
%hook _SBSystemApertureMagiciansCurtainView

- (void)layoutSubviews {
    %orig;
    if (LIEnabled && LIFixSquareCompact) {
        self.hidden = self.bounds.size.height < 60.0;
    }
}

%end

%end

%ctor {
    LIReloadPrefs();
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, LIPrefsChanged, (CFStringRef)LIPrefsChangedNotification, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    // Immediate installation: the compact curtain radius is set
    // during the first layout, before any delayed hook could catch
    // it. The SpringBoard hang that motivated delaying turned out
    // to be another tweak deadlocking daemons, not this hook.
    %init(LilIsla8);
}
