# cam

A tiny macOS app that opens a small floating window showing your camera. That's all it does.

![The cam window floating over a terminal after running cam](assets/screenshot.png)

- **Floating mirror.** A borderless 320×240 window that starts in the bottom-right corner and stays above other windows. The video is mirrored like a selfie camera.
- **Doesn't take focus.** The window shows up without taking keyboard focus, so you keep typing wherever you were.
- **Runs detached.** `cam` gives you your prompt back right away, and the window stays open after you close the terminal.
- **Single instance.** Running `cam` again while it's open brings the existing window forward.
- **Move and resize.** Drag anywhere on the video to move the window, and drag its edges to resize it.

Useful for checking how you look before a call, or keeping your face on screen while you record or present.

## Requirements

- macOS
- Xcode Command Line Tools for `swiftc` (`xcode-select --install`)

## Build

```sh
swiftc cam.swift -o cam
```

## Add `cam` as a terminal command

Symlink the built binary into a folder on your `PATH` so you can run `cam` from any directory:

```sh
sudo mkdir -p /usr/local/bin
sudo ln -sf "$(pwd)/cam" /usr/local/bin/cam
```

Run this from the project folder after building. The symlink points at the binary, so when you rebuild with `swiftc`, the `cam` command picks up the new version automatically.

Check that it works:

```sh
which cam   # → /usr/local/bin/cam
```

<details>
<summary>Prefer not to use sudo? Use <code>~/bin</code> instead</summary>

```sh
mkdir -p ~/bin
ln -sf "$(pwd)/cam" ~/bin/cam
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
```

</details>

## Usage

| Command    | What it does                                                     |
| ---------- | ---------------------------------------------------------------- |
| `cam`      | Open the camera window, or bring it forward if it's already open |
| `cam exit` | Close the running camera window                                  |

You can also quit by closing the window, or by clicking it and pressing **Esc** or **Q**.

## Camera permission

The first time you run `cam`, macOS asks for camera access for your terminal app (Terminal, iTerm, VS Code, and so on). If you denied it, turn it back on in **System Settings → Privacy & Security → Camera**, then run `cam` again.

## Uninstall

```sh
sudo rm /usr/local/bin/cam   # or: rm ~/bin/cam
```
