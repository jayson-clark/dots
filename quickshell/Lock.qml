import QtQuick
import Quickshell
import Quickshell.Macos
import Quickshell.Services.Pam

// Cmd+Escape: a cover over every screen, unlocked with the account password.
// macOS keeps its own lock screen, so this is not a security boundary: keep
// "require password after sleep" on in System Settings.
Scope {
    id: lock

    property string typed: ""
    property string verdict: ""

    PamContext {
        id: pam
        // macOS's "screensaver" policy never prompts; "login" checks the password.
        config: "login"
        onPamMessage: {
            if (responseRequired)
                respond(lock.typed);
        }
        onCompleted: result => {
            lock.typed = "";
            if (result === PamResult.Success) {
                lock.verdict = "";
                ShellState.locked = false;
            } else {
                lock.verdict = "That was not it.";
            }
        }
        onError: {
            lock.typed = "";
            lock.verdict = "The password could not be checked.";
        }
    }

    MacSessionLock {
        locked: ShellState.locked

        MacSessionLockSurface {
            id: surface
            color: Theme.bg

            SystemClock {
                id: now
                precision: SystemClock.Seconds
            }

            Column {
                anchors.centerIn: parent
                spacing: 10

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(now.date, "HH:mm")
                    color: Theme.fg
                    font.family: Theme.sans
                    font.pixelSize: 140
                    font.weight: Font.Light
                    font.letterSpacing: -4
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDate(now.date, "dddd d MMMM")
                    color: Theme.dim
                    font.family: Theme.sans
                    font.pixelSize: Theme.text
                }
                Item {
                    width: 1
                    height: 48
                }
                // The password, as one dot per character. A real (hidden) text
                // field takes the typing, so the input method delivers it.
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 320
                    height: 28
                    TextInput {
                        id: field
                        anchors.fill: parent
                        focus: true
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        horizontalAlignment: TextInput.AlignHCenter
                        color: Theme.fg
                        font.family: Theme.mono
                        font.pixelSize: 20
                        font.letterSpacing: 4
                        enabled: !pam.active
                        cursorDelegate: Item {}
                        onAccepted: {
                            if (text.length === 0)
                                return;
                            lock.typed = text;
                            text = "";
                            lock.verdict = "";
                            pam.start();
                        }
                        Keys.onEscapePressed: text = ""
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: field.text.length === 0
                        text: pam.active ? "checking" : "password"
                        color: Theme.faint
                        font.family: Theme.mono
                        font.pixelSize: 20
                        font.letterSpacing: 4
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: lock.verdict
                    color: Theme.signal
                    font.family: Theme.sans
                    font.pixelSize: Theme.text
                }
            }

        }
    }
}
