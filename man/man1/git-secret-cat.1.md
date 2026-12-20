git-secret-cat - decrypts files passed on command line to stdout.
=============================================

## SYNOPSIS

    git secret cat [-d dir] [-p password] filename [filenames]


## DESCRIPTION
`git-secret-cat` - prints the decrypted contents of the passed files.

As with `git-secret-reveal`, you'll need to have the private key for one of the emails allowed to
decrypt this repo in your personal keyring.

Note this command can be affected by the `SECRETS_PINENTRY` environment variable. See
(See [git-secret(7)](https://sobolevn.me/git-secret/git-secret) for information using `SECRETS_PINENTRY`.


## OPTIONS

    -d  - specifies `--homedir` option for the `gpg`, use this option if you store your keys in a custom location.
    -p  - passphrase for the gpg key, for non-interactive use. git-secret passes it to `gpg` with `--passphrase-fd`.
          Other users can see it in `ps` while the command runs, and your shell saves it in its history:
          prefer `SECRETS_GPG_PASSPHRASE`, or leave both out to have `gpg` ask for the passphrase.
    -h  - shows help.


## MANUAL

Run `man git-secret-cat` to see this document.


## SEE ALSO

[git-secret-init(1)](https://sobolevn.me/git-secret/git-secret-init), [git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell), [git-secret-add(1)](https://sobolevn.me/git-secret/git-secret-add), [git-secret-hide(1)](https://sobolevn.me/git-secret/git-secret-hide), [git-secret-reveal(1)](https://sobolevn.me/git-secret/git-secret-cat)
