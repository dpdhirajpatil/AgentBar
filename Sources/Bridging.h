// Private AppKit APIs used to put an item in the Touch Bar Control Strip and
// present a "system modal" Touch Bar that works no matter which app is in front.
// These are undocumented (same ones used by MTMR / Pock) and resolved at runtime.
#import <AppKit/AppKit.h>

@interface NSTouchBarItem (AgentBarPrivate)
+ (void)addSystemTrayItem:(NSTouchBarItem *)item NS_SWIFT_NAME(agentbar_addSystemTrayItem(_:));
+ (void)removeSystemTrayItem:(NSTouchBarItem *)item NS_SWIFT_NAME(agentbar_removeSystemTrayItem(_:));
@end

@interface NSTouchBar (AgentBarPrivate)
+ (void)presentSystemModalTouchBar:(NSTouchBar *)touchBar
          systemTrayItemIdentifier:(NSTouchBarItemIdentifier)identifier
    NS_SWIFT_NAME(agentbar_presentSystemModal(_:trayIdentifier:));
+ (void)minimizeSystemModalTouchBar:(NSTouchBar *)touchBar
    NS_SWIFT_NAME(agentbar_minimizeSystemModal(_:));
+ (void)dismissSystemModalTouchBar:(NSTouchBar *)touchBar
    NS_SWIFT_NAME(agentbar_dismissSystemModal(_:));
@end
