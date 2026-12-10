// 1ns-B08 (LAUNCH-sub-visibility) test block, to append to the controller
// target's main-tip test file (not bridge-readable; same REQUEST file
// prerequisite as 1ns-223). check(_:_:) assumed.

// V1: the recorded launch decision (hidden) renders EXACTLY the literal it
//     replaces, so the change is behavior-preserving at the argument list.
check(LaunchSubVisibility(visible: false, hudReason: "r").mpvArgument == "--sub-visibility=no", "V1 hidden renders the exact current literal")
// V2: visible renders yes.
check(LaunchSubVisibility(visible: true, hudReason: "r").mpvArgument == "--sub-visibility=yes", "V2 visible renders yes")
// V3: the HUD reason is carried on the value.
check(LaunchSubVisibility(visible: false, hudReason: "hidden at launch").hudReason == "hidden at launch", "V3 reason carried")
// V4: two values with the same decision but different reasons differ.
check(LaunchSubVisibility(visible: false, hudReason: "a") != LaunchSubVisibility(visible: false, hudReason: "b"), "V4 reason is part of the value")
