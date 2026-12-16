# dotfiles

```sh
curl -fsSL https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh | bash
```

Undo: removes the lines it added to `~/.bashrc` and `~/.gitconfig` (asks first), then prints the commands to remove Homebrew, Docker, the tool data and this repo:

```sh
curl -fsSL https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh | bash -s -- --undo
```

Check that GitHub serves the latest `bootstrap.sh` (it can cache an old one for 5 minutes after a push):

```sh
u=https://raw.githubusercontent.com/jotavare/dotfiles/main/bootstrap.sh; [ "$(curl -fsSL $u | git hash-object --stdin)" = "$(curl -fsSL https://api.github.com/repos/jotavare/dotfiles/contents/bootstrap.sh | awk -F'"' '/"sha"/ && !n++ {print $4}')" ] && echo "latest" || echo "old copy, wait a few minutes"
```
