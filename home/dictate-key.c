// dictate-key DICTATE: holding F18 runs `DICTATE start`, releasing `DICTATE stop`.
// Carbon hotkeys see key up and need no Input Monitoring.
// dictate-key paste: presses Cmd+V; needs Accessibility.

#include <Carbon/Carbon.h>
#include <spawn.h>
#include <sys/wait.h>

extern char **environ;
static char *dictate;

static OSStatus on_key(EventHandlerCallRef call, EventRef event, void *data) {
  char *argv[] = {dictate, GetEventKind(event) == kEventHotKeyPressed ? "start" : "stop", NULL};
  pid_t pid;
  // Waits, so a release queues behind its press.
  if (posix_spawn(&pid, dictate, NULL, NULL, argv, environ) == 0) waitpid(pid, NULL, 0);
  return noErr;
}

static void paste(void) {
  for (int down = 1; down >= 0; down--) {
    CGEventRef e = CGEventCreateKeyboardEvent(NULL, kVK_ANSI_V, down);
    CGEventSetFlags(e, kCGEventFlagMaskCommand);
    CGEventPost(kCGHIDEventTap, e);
    CFRelease(e);
  }
}

int main(int argc, char **argv) {
  if (argc != 2) return 2;
  if (strcmp(argv[1], "paste") == 0) {
    paste();
    return 0;
  }
  dictate = argv[1];

  // Paste fails silently without Accessibility: ask now, so macOS lists us.
  const void *keys[] = {kAXTrustedCheckOptionPrompt}, *values[] = {kCFBooleanTrue};
  AXIsProcessTrustedWithOptions(CFDictionaryCreate(NULL, keys, values, 1, NULL, NULL));

  EventTypeSpec types[] = {
      {kEventClassKeyboard, kEventHotKeyPressed},
      {kEventClassKeyboard, kEventHotKeyReleased},
  };
  InstallApplicationEventHandler(on_key, 2, types, NULL, NULL);
  EventHotKeyRef ref;
  EventHotKeyID id = {'dict', 1};
  if (RegisterEventHotKey(kVK_F18, 0, id, GetApplicationEventTarget(), 0, &ref) != noErr) return 1;
  EventRef event;
  while (ReceiveNextEvent(0, NULL, kEventDurationForever, true, &event) == noErr) {
    SendEventToEventTarget(event, GetEventDispatcherTarget());
    ReleaseEvent(event);
  }
  return 1;
}
