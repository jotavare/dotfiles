#!/usr/bin/env bash
# cs: cheat sheet for the tools in these dotfiles.
#   cs            everything
#   cs fzf        one section (any part of its name)
#   cs -s push    lines matching a word, across all sections
# bashrc.sh makes `cs` run this file. Edit it here, in the repo.
set -euo pipefail

sheet() {
cat <<'SHEET'
## keyboard (Portuguese layout)
Esc then <key>                  # same as Alt+<key>; right Alt is AltGr and won't work

## brew (packages)
brew list                       # installed packages
brew info <name>                # details about a package
brew outdated                   # what has updates
brew upgrade                    # update everything
brew search <word>              # find a package
# add tools permanently in Brewfile, then run bootstrap.sh

## starship (prompt)
starship explain                # what each part of the prompt means
starship preset --list          # available looks
starship preset --force tokyo-night -o ~/.config/starship.toml   # apply a look
rm ~/.config/starship.toml      # back to the default look
# git symbols: ! modified  ? untracked  + staged  ⇡ ahead  ⇣ behind

## fzf (fuzzy finder)
Ctrl+R                          # history search
Ctrl+T                          # pick a file, paste its path
Esc c  (Alt+C)                  # pick a folder below here and cd into it
vim **<Tab>                     # fuzzy-complete paths after any command
# inside fzf: type to filter, Ctrl+J/K or arrows to move, Enter to pick, Esc to cancel

## zoxide (smarter cd)
z dot                           # jump to best match, e.g. ~/Projects/dotfiles
z proj dot                      # several words narrow it down
zi                              # pick interactively with fzf
z -                             # previous folder
zoxide query --list --score     # what it has learned

## eza (ls)
ls                              # eza: icons and colours
ls -l --git                     # long list + git status per file
ls -la                          # long list including hidden files
tree                            # eza --tree (-L 2: only 2 levels)
\ls                             # the original ls

## bat (cat)
cat file.py                     # bat, highlighted, no line numbers (clean to copy)
bat file.py                     # full view: line numbers, git changes, pager
bat -l json < data              # force a language for stdin
man tar                         # man pages are coloured by bat
\cat                            # the original cat

## ripgrep (rg)
rg word                         # search here and below; skips .git and ignored files
rg -i word                      # case-insensitive
rg -w word                      # whole word only
rg word -t py                   # only Python files (rg --type-list for types)
rg -l word                      # only the file names
rg --hidden word                # include hidden files
rg -C 2 word                    # 2 lines of context

## fd (find)
fd name                         # files/folders whose name contains "name"
fd -e md                        # by extension
fd -t d name                    # folders only (-t f files only)
fd -H name                      # include hidden files
fd name ~/Projects              # search somewhere else
fd -e log -x rm                 # run a command on each result

## tmux (prefix = Ctrl+B, then the key)
tmux                            # start a new session
tmux new -s name                # new session with a name
tmux ls                         # list sessions
tmux a                          # reattach to the last session (tmux a -t name)
C-b ?                           # every key binding
C-b % / C-b "                   # split right / down
C-b arrows                      # move between panes
C-b z                           # zoom pane full screen, again to restore
C-b x                           # close pane
C-b c / C-b 1..9                # new window / go to window
C-b ,                           # rename window
C-b w                           # pick any window or session from a tree
C-b d                           # detach: session keeps running, tmux a to return
C-b [                           # scroll/copy mode (q to quit)

## gh (GitHub CLI)
gh auth status                  # logged in? which account and scopes
gh auth login                   # log in (new machine), then git push just works
gh repo clone jotavare/<repo>    # clone any of your repos, private too
gh repo create <name> --private --source . --push   # publish a local folder
gh repo view --web              # open this repo in the browser
gh pr create                    # open a pull request from the current branch
gh pr list / gh pr checkout 12  # list PRs / switch to PR #12 (alias: gh co 12)
gh pr status                    # your PRs and their checks
gh issue list / gh issue create # issues
gh run list / gh run watch      # GitHub Actions runs / follow the latest live
gh browse                       # open the current repo/folder on github.com

## claude (Claude Code)
claude                          # start in the current folder (first run: log in)
claude -c                       # continue the last conversation here
claude -r                       # pick an older conversation to resume
claude -p "question"            # one answer, no session (pipes: cat f | claude -p "...")
brew upgrade claude-code        # update (installed with Homebrew)
/clear /compact /model /config  # inside: new chat, shrink context, model, settings
! <command>                     # inside: run a shell command, output goes to the chat
Shift+Tab                       # inside: cycle modes (normal / auto-accept / plan)

## helm
helm search hub <name>          # find a chart on Artifact Hub
helm show values <repo/chart>   # the chart's default values, to copy what you change
helm template <name> <chart> -f values.yaml   # render to YAML, install nothing
helm pull oci://<registry>/<chart> --version <v>   # download a chart to read it
helm list -A                    # releases installed by helm (Argo CD's apps don't show)

## kubectl cnpg (CloudNativePG)
k cnpg status <cluster> -n <ns>   # health, primary, replication, backups
k cnpg psql <cluster> -n <ns>     # psql into the primary as postgres
k cnpg restart <cluster> -n <ns>  # rolling restart
k cnpg logs cluster <cluster> -n <ns>   # Postgres logs, pretty (add | k cnpg logs pretty)

## psql
psql -h <host> -U <user> -d <db>  # connect (password from PGPASSWORD or ~/.pgpass)
\l  \c <db>  \dt  \d <table>      # inside: databases, switch, tables, describe
\x                              # inside: toggle wide rows to vertical
\q                              # inside: quit

## docker (Docker Engine from docker.com, added by bootstrap.sh)
docker ps / docker ps -a        # running containers / all, stopped too
docker run --rm -it <image> sh  # throwaway container with a shell
docker logs -f <name>           # follow a container's logs
docker exec -it <name> sh       # shell inside a running container
docker images / docker system df  # images / disk used by docker
docker system prune             # remove stopped containers, unused networks, dangling images
docker compose up -d            # start the compose.yaml in this folder, in background
docker compose ps / logs -f     # its services / follow their logs
docker compose down             # stop and remove them (-v: volumes too)
docker compose pull && docker compose up -d   # update images and restart

## lazydocker (Docker UI)
lazydocker                      # containers, images, volumes, logs in one screen
Tab / arrows                    # inside: move between panels / items
Enter / [ ]                     # inside: focus the item / change tab (logs, stats, ...)
r / s / d                       # inside: restart / stop / remove (asks first)
? / q                           # inside: all keys / quit

## dive (image layers)
dive <image>                    # browse each layer and the files it adds
Tab / Ctrl+U                    # inside: switch panel / show only changed files
dive --ci <image>               # just print the wasted space and pass/fail

## hadolint (Dockerfile linter)
hadolint Dockerfile             # list problems, each with a rule code (DL3008, ...)
# hadolint ignore=DL3008        # comment above a line to skip one rule there

## yt-dlp (video/audio downloader)
yt-dlp <url>                    # best quality, video+audio merged (needs ffmpeg)
yt-dlp -F <url>                 # list available formats
yt-dlp -f 137+140 <url>         # pick formats by ID from -F
yt-dlp -x --audio-format mp3 <url>   # audio only, as mp3
yt-dlp -S res:1080 <url>        # prefer 1080p or less
yt-dlp --write-subs --sub-langs en <url>   # also download subtitles
yt-dlp -o '%(title)s.%(ext)s' <url>        # choose the file name
yt-dlp <playlist-url>           # whole playlist (--no-playlist: just the one video)
# update with brew upgrade yt-dlp (yt-dlp -U does not work on brew installs)

## kubectl (k)
k get pods                      # pods in the current namespace (-A: all namespaces)
k get all -n <ns>               # everything in a namespace
k describe pod <name>           # details + recent events (why it isn't starting)
k logs -f <pod>                 # follow logs (-c <container> if several)
k exec -it <pod> -- sh          # shell inside a container
k apply -f file.yaml            # create/update from a file
k config get-contexts           # clusters you can talk to
k config use-context <name>     # switch cluster
# Tab completes resources and names, also after `k`
# k and kubectl run kubecolor: the same commands, with colours

## k9s (Kubernetes UI)
k9s                             # open the current context (-n <ns>, --readonly)
:pods  :deploy  :svc  :ns       # inside: jump to a resource type (Tab completes)
/text                           # inside: filter the list
l / s / d / e                   # inside: logs / shell / describe / edit the selected item
Ctrl+D / Ctrl+K                 # inside: delete / kill (asks first)
? / Esc / :q                    # inside: all keys / back / quit

## kubectx / kubens (switch cluster or namespace)
kubectx                         # list contexts, pick one (fzf menu)
kubectx <name> / kubectx -      # switch to a context / back to the previous one
kubens <ns> / kubens -          # switch namespace / back to the previous one
kubens -c                       # current namespace

## yq (jq for YAML)
yq '.spec.replicas' deploy.yaml # read a value
yq -i '.image.tag = "v2"' values.yaml   # change a file in place
yq -o json file.yaml            # convert YAML to JSON (-p json -o yaml: back)
k get pod <name> -o yaml | yq '.status'   # dig into kubectl output

## git-delta (git diffs)
git diff / git show / git log -p   # coloured by delta (set in gitconfig)
n / N                           # inside delta: next / previous file
delta a.txt b.txt               # diff two files
git -c core.pager=less diff     # one diff without delta

## lazygit (git UI)
lazygit                         # in a repo: status, files, branches, commits
space / a                       # inside: stage file / stage all
c / P / p                       # inside: commit / push / pull
Enter                           # inside: open a file (stage single lines with space)
? / q                           # inside: all keys / quit

## direnv (per-folder env vars)
echo 'export FOO=bar' > .envrc  # env vars for this folder and below
direnv allow                    # trust it (again after each edit to .envrc)
direnv deny                     # stop loading it
# vars load on cd in, unload on cd out; keep secrets out of git (.gitignore .envrc)

## btop, dust (system and disk)
btop                            # CPU, memory, disks, processes (f filter, k kill, q quit)
dust                            # biggest folders here, biggest last (-d 2: depth, -r: biggest first)

## jq (JSON)
jq . file.json                  # pretty print
jq '.items[].name' file.json    # pick fields
jq -r '.token' file.json        # raw text, no quotes
curl -s <url> | jq '.[0]'       # first item of an API answer

## 7zz (sevenzip: zip, rar, 7z)
7zz x file.rar                  # extract here, with folders
7zz l file.zip                  # list what is inside
7zz a out.7z folder/            # make an archive (out.zip: a zip)

## glab (GitLab CLI)
glab auth login                 # log in (once per machine)
glab repo clone <group>/<repo>  # clone
glab mr create / glab mr list   # merge requests: open one / list them
glab mr checkout 12             # switch to merge request !12
glab ci status / glab ci view   # pipeline of this branch / follow it live
glab issue list                 # issues

## copilot (GitHub Copilot CLI)
copilot                         # start in the current folder
copilot login                   # log in (first run)
copilot -p "question"           # one answer, no session
copilot update                  # update now
copilot sessions --help         # saved sessions

## pi (pi coding agent)
pi                              # start in the current folder
pi auth --help                  # log in to a provider (or /login inside)
pi -c / pi -r                   # continue the last session / pick one
pi -p "question"                # one answer, then exit
pi update                       # update pi and its extensions

## openshell (sandbox for AI agents)
openshell term                  # interactive UI
openshell status                # gateway status
openshell doctor                # find gateway problems
openshell sandbox --help        # manage sandboxes

## az (Azure CLI)
az login                        # log in (opens the browser)
az account show                 # current subscription
az account list -o table        # all subscriptions
az account set -s <name-or-id>  # switch subscription
az aks get-credentials -g <group> -n <cluster>   # add an AKS cluster to kubectl

## gcloud (Google Cloud CLI)
gcloud auth login               # log in (opens the browser)
gcloud config list              # current account and project
gcloud config set project <id>  # switch project
gcloud projects list            # all projects

## argocd (Argo CD)
argocd login <server>           # log in
argocd app list                 # apps and their sync status
argocd app get <app>            # details of one app
argocd app diff <app>           # what a sync would change
argocd app sync <app>           # sync now

## acli (Jira, Confluence)
acli auth --help                # log in to Atlassian accounts (OAuth)
acli jira workitem --help       # Jira work items
acli confluence --help          # Confluence

## jf (JFrog CLI)
jf config add                   # add an Artifactory server (asks the details)
jf config show                  # servers you added
jf rt ping                      # test the connection
jf rt upload <file> <repo>/<path>/   # upload a file
jf rt download <repo>/<path>    # download

## vault (HashiCorp Vault)
export VAULT_ADDR=https://<server>   # the server to use
vault login -method=oidc        # log in (or: vault login, then paste a token)
vault status                    # server status
vault kv get secret/<path>      # read a secret
vault kv put secret/<path> key=value   # write a secret

## go
go mod init <module>            # new module
go run . / go build             # run / build the program here
go test ./...                   # all tests
go get <pkg>@latest             # add or update a dependency
go mod tidy                     # clean go.mod and go.sum

## uv (Python)
uv init <name>                  # new project with pyproject.toml
uv add <pkg> / uv remove <pkg>  # add / remove a package
uv run main.py                  # run in the project's environment
uv sync                         # install what the lock file says
uv python install 3.13          # install a Python version
uvx <tool>                      # run a tool once, without installing it

## node (npm, npx)
npm install / npm ci            # install packages (ci: exactly the lock file)
npm install <pkg> / -D <pkg>    # add a package / a dev package
npm run <script>                # run a script from package.json
npx <tool>                      # run a tool without installing it
npm outdated / npm update       # what has updates / update them

## dotnet (.NET, NuGet)
dotnet new console -o app       # new project (dotnet new list: all templates)
dotnet build / dotnet run       # build / run the project here
dotnet test                     # run the tests
dotnet add package <name>       # add a NuGet package
dotnet nuget list source        # NuGet sources

## shellcheck, shfmt (shell scripts)
shellcheck script.sh            # find bugs in a script
shfmt -d script.sh              # show format changes (-w: write them)

## ffmpeg (video and audio)
ffmpeg -i in.mov out.mp4        # convert
ffmpeg -i in.mp4 -vn -c:a copy out.m4a   # audio only, no re-encode
ffmpeg -ss 00:01:00 -to 00:02:00 -i in.mp4 -c copy part.mp4   # cut a part
ffprobe in.mp4                  # streams and codecs

## shell keys (bash)
Ctrl+A / Ctrl+E                 # start / end of line
Ctrl+W                          # delete word before cursor
Ctrl+U / Ctrl+K                 # delete to start / end of line
Ctrl+L                          # clear screen
!!                              # repeat last command (sudo !!)
cd -                            # previous folder
exec bash                       # reload config in this terminal
SHEET
}

# Colours only when printing to a terminal.
if [ -t 1 ]; then
    H=$'\033[1;34m' C=$'\033[2m' R=$'\033[0m'
else
    H='' C='' R=''
fi

paint() {
    while IFS= read -r line; do
        case "$line" in
            '## '*) printf '%s%s%s\n' "$H" "${line#'## '}" "$R" ;;
            '# '*) printf '%s%s%s\n' "$C" "$line" "$R" ;;
            *'#'*) printf '%s%s%s%s\n' "${line%%#*}" "$C" "#${line#*#}" "$R" ;;
            *) printf '%s\n' "$line" ;;
        esac
    done
}

case "${1:-}" in
    '') sheet | paint ;;
    -h | --help) sed -n '2,7s/^# \{0,1\}//p' "$0" ;;
    -s) [ -n "${2:-}" ] || { echo "usage: cs -s <word>" >&2; exit 1; }
        out="$(sheet | grep -i -- "$2" | grep -v '^## ' || true)"
        [ -n "$out" ] || { echo "no lines matching '$2'" >&2; exit 1; }
        printf '%s\n' "$out" | paint ;;
    *)  # print the sections whose title contains the word
        out="$(sheet | awk -v q="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" '
            /^## / { show = index(tolower($0), q) > 0 }
            show')"
        [ -n "$out" ] || { echo "no section matching '$1' (try: cs -s $1)" >&2; exit 1; }
        printf '%s\n' "$out" | paint ;;
esac
