
# 📦 `aidyland911/cka-tools`

Containerized toolkit for **CKA / CKAD prep** and Kubernetes daily work.
It comes preloaded with the most common tools, Starship prompt, and tmux config tuned for exam efficiency.

---

## 🐧 Two Images

Both images are built from one `Dockerfile`, with the same tools, versions, aliases and dotfiles. Only the operating system differs.

| Target   | Base                 | Pick it when                                     |
| -------- | -------------------- | ------------------------------------------------ |
| `alpine` | Alpine 3.25.1        | You want the smaller image                       |
| `debian` | Debian trixie (slim) | You need to add software that requires glibc     |

Images are amd64 only. Use a versioned tag such as `v8-alpine`, not `latest`.

## 🚀 How to Run

Both images are on [Docker Hub](https://hub.docker.com/r/aidyland911/cka-tools/tags). Use `v8-debian` for the Debian one.

```bash
docker run -it --rm \
  --name cka-tools \
  --hostname cka-tools \
  -v $HOME/.kube:/home/student/.kube \
  aidyland911/cka-tools:v8-alpine
```

Windows PowerShell:

```powershell
docker run -it --rm `
  --name cka-tools `
  --hostname cka-tools `
  -v "$HOME\.kube:/home/student/.kube" `
  aidyland911/cka-tools:v8-alpine
```

## 🔨 How to Build

Needs Docker with BuildKit (the `docker buildx` plugin).

```bash
docker build --target alpine --build-arg IMAGE_VERSION=v8 -t cka-tools:v8-alpine .
docker build --target debian --build-arg IMAGE_VERSION=v8 -t cka-tools:v8-debian .

# run the same checks as CI
tests/check-image.sh cka-tools:v8-alpine
tests/check-image.sh cka-tools:v8-debian
```

To bump a tool, change its version **and** SHA256 at the top of the `Dockerfile`. The build fails if they don't match.

To publish a release, push a version tag (`git tag v8 && git push origin v8`). GitHub builds and checks both images, then pushes them to Docker Hub. A published version is never overwritten.

---

## 🔧 Installed Tools

| Tool                   | Version | Notes                                          |
| ---------------------- | ------- | ---------------------------------------------- |
| **kubectl**            | 1.38.0  | Main CLI                                       |
| **kubectx / kubens**   | 0.11.0  | Switch context / namespace quickly             |
| **helm**               | 4.3.3   | Helm charts                                    |
| **kustomize**          | 5.8.3   | Manifest customization                         |
| **k9s**                | 0.60.0  | Terminal UI for clusters                       |
| **stern**              | 1.35.0  | Log tailing                                    |
| **yq**                 | 4.55.1  | YAML processor                                 |
| **oh-my-posh**         | 31.7.0  | Optional prompt, off until you run `ompon`     |
| **lnav**               | 0.14.1  | Log viewer: `k logs web \| lnav`                |
| **jless**              | 0.9.0   | JSON/YAML tree viewer, `yy` copies, `yp` copies the path |
| **kubectl neat**       | 2.0.4   | Hides server-generated fields                  |
| **tmux**               | 3.8a    | Built from source, dual prefix (Ctrl-j, Ctrl-f) |
| **starship**           | 1.28.0  | Custom prompt                                  |
| **thefuck**            | pinned commit | Type `fk` to fix the last command        |
| **tldr**               | 3.4.3   | Short command help, alias `tl` (needs internet) |
| **fzf**, **jq**, **openssl**, `dig`, `mtr`, `ncdu`, … | from the OS | Versions follow the base image |

---

## ⌨️ Aliases & Shortcuts

Loaded from `/etc/bashrc.d/10-cka.sh`:

* `k` → `kubectl`
* `kgp` → `kubectl get pods -o wide`
* `kgn` → `kubectl get nodes -o wide`
* `kgsvc` → `kubectl get svc -o wide`
* `kga` → `kubectl get all`
* `kdesc` → `kubectl describe`
* `kl` → `kubectl logs`
* `klf` → `kubectl logs -f`
* `kx` → `kubectl exec -it`
* `kaf` → `kubectl apply -f`
* `kdf` → `kubectl delete -f`
* `ky` → `kubectl -o yaml`
* `kc` → `kubectx`
* `kn` → `kubens`

### Functions

* `ksetns <ns>` → set current namespace
* `ksecret <name>` → decode secret data
* `kj <type> <name>` → browse an object in jless, cleaned by `kubectl neat`
* `kjr <type> <name>` → the same with everything, including `status`
* `kpf <pod> <local:remote> [container]` → port-forward
* `kshell <pod> [container]` → exec into a pod with bash/sh
* `kdebug <pod> [container]` → ephemeral debug container (busybox)
* `krunbb <name> [ns]` → run BusyBox pod (sleep)
* `krunng <name> [ns]` → run nginx pod + expose

---

## 🖥️ Tmux Setup

* Prefix = `Ctrl-j` (primary) and `Ctrl-f` (secondary)
* Reload config = `<prefix> r`
* Split panes: `v` (vertical), `h` (horizontal)
* Alt+Arrows = move between panes
* Shift+Arrows = switch windows
* `<prefix> z` = zoom a pane
* `<prefix> P` = start or stop logging the pane to `~/tmux-*.log` as readable text
* `<prefix> [` = copy mode: `v` selects, `y` copies to your terminal's clipboard

---

## 🌟 Starship Prompt

Prompt shows:

```
[context|namespace] (admin@cka-tools) ~/dir ➜
```

* Kubernetes context + namespace
* Hostname = `cka-tools`
* Current directory
* ➜ or ✖ symbol based on last command exit code

Prefer oh-my-posh? Run `ompon` to switch the current shell, and `ompoff` to go back. Its theme needs a [Nerd Font](https://www.nerdfonts.com) in your terminal.

---

## 🛠 Tips

* Suppress kubeconfig permission warnings:

  ```bash
  export KUBECONFIG_WARNINGS=false
  ```

  (already auto-sanitized inside image)

* Start directly in tmux:

  ```bash
  docker run -it --rm aidyland911/cka-tools:v8-alpine tmux
  ```

* Check that every tool is present and at its pinned version:

  ```bash
  verify-cka-tools
  ```

---

## 📚 Example Usage

```bash
# switch ns quickly
kn kube-system

# run a debug pod
krunbb debug
kshell debug

# view logs of all pods with label
stern -l app=nginx
```

