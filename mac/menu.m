// Adds "About bloodmark" and "Check for Updates…" to the app menu. The window toolkit builds that
// menu itself and has no way to add to it. What is picked waits here until the window loop asks.
#import <AppKit/AppKit.h>
#include <stdint.h>

static uint32_t g_picked = 0;

@interface BloodmarkMenu : NSObject
- (void)pick:(NSMenuItem *)item;
@end

@implementation BloodmarkMenu
- (void)pick:(NSMenuItem *)item {
    g_picked = (uint32_t)item.tag;
    // Wakes the window loop, so it asks at once.
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0] atStart:NO];
}
@end

// Returns whether the items are there. Call it on the main thread, once a window is open.
bool bloodmark_menu_add(void) {
    static BloodmarkMenu *target = nil;
    if (target) return true;
    NSMenu *menu = [NSApp mainMenu].itemArray.firstObject.submenu;
    if (!menu) return false;
    target = [[BloodmarkMenu alloc] init];
    NSArray<NSString *> *names = @[ @"About bloodmark", @"Check for Updates…" ];
    for (NSUInteger i = 0; i < names.count; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:names[i] action:@selector(pick:) keyEquivalent:@""];
        item.target = target;
        item.tag = (NSInteger)i + 1;
        [menu insertItem:item atIndex:(NSInteger)i];
    }
    [menu insertItem:[NSMenuItem separatorItem] atIndex:(NSInteger)names.count];
    return true;
}

// The item picked since the last time: 1 for About, 2 for Check for Updates, 0 for none.
uint32_t bloodmark_menu_take(void) {
    uint32_t picked = g_picked;
    g_picked = 0;
    return picked;
}
