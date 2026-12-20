git-secret-reveal - decrypts all added files.
=============================================

## SYNOPSIS

    git secret reveal [-f] [-F] [-P] [-v] [-d dir] [-p password] [pathspec]...


## DESCRIPTION
`git-secret-reveal` - decrypts passed files, or all files considered secret by `git-secret`.

Under the hood, `reveal` uses the `gpg --decrypt` command
and your private key (typically from your personal keyring in your
home directory) to _decrypt_ files.

Therefore, for this operation to succeed, your personal keyring must contain a private key 
matching one of the public keys which were used to encrypt the secrets --
i.e., one of the public keys in your repo's `git-secret` keyring when the file was encrypted. 

## PERMISSIONS AND OWNERSHIP

Revealed files hold secrets, so give them permissions no wider than needed: for instance, only the user
or group of the software that reads them at runtime. They are owned by whoever runs `reveal`, so run it
as that user, or `chown` the files afterwards.

`gpg` creates revealed files according to your umask; with a typical umask of `022`, any user on the
machine can read them (`rw-r--r--`). `reveal -f` replaces existing files, so permissions you set on
them earlier can be lost.

With `-P`, each revealed file gets the permissions of its encrypted file. git records only whether a
file is executable, so set the permissions you need on the encrypted files first, then reveal with `-P`:

    chmod 640 path/to/file.secret    # owner and group; git doesn't treat this as a change
    git secret reveal -P

Or reveal with a stricter umask, which works without `-P`:

    (umask 027 && git secret reveal)    # owner and group; use 077 for owner only



## OPTIONS

    -f  - forces gpg to overwrite existing files without prompt.
    -F  - forces reveal to continue even if a file fails to decrypt.
    -d  - specifies `--homedir` option for the `gpg`, basically use this option if you store your keys in a custom location.
    -v  - verbose, shows extra information.
    -p  - passphrase for the gpg key, for non-interactive use. git-secret passes it to `gpg` with `--passphrase-fd`.
          Other users can see it in `ps` while the command runs, and your shell saves it in its history:
          prefer `SECRETS_GPG_PASSPHRASE`, or leave both out to have `gpg` ask for the passphrase.
    -P  - preserve permissions of encrypted file in unencrypted file. See PERMISSIONS AND OWNERSHIP above.
    -h  - shows help.


## ENV VARIABLES

- `SECRETS_GPG_COMMAND` changes the default `gpg` command to anything else
- `SECRETS_GPG_PASSPHRASE` is the passphrase for the gpg key when `-p` is not given; unlike `-p`, other users can't see it in `ps`
- `SECRETS_GPG_ARMOR` is a boolean to enable [`--armor` mode](https://www.gnupg.org/gph/en/manual/r1290.html) to store secrets in text format over binary
- `SECRETS_DIR` changes the default `.gitsecret/` folder to another name as documented at [git-secret(7)](https://sobolevn.me/git-secret/)
- `SECRETS_EXTENSION` changes the default `.secret` file extension
- `SECRETS_VERBOSE` changes the output verbosity as documented at [git-secret(7)](https://sobolevn.me/git-secret/)
- `SECRETS_PINENTRY` changes the [`gpg --pinentry` mode](https://github.com/gpg/pinentry) as documented at [git-secret(7)](https://sobolevn.me/git-secret/)


## MANUAL

Run `man git-secret-reveal` to see this document.


## SEE ALSO

[git-secret-init(1)](https://sobolevn.me/git-secret/git-secret-init), [git-secret-cat(1)](https://sobolevn.me/git-secret/git-secret-cat),
[git-secret-tell(1)](https://sobolevn.me/git-secret/git-secret-tell), [git-secret-add(1)](https://sobolevn.me/git-secret/git-secret-add),
[git-secret-hide(1)](https://sobolevn.me/git-secret/git-secret-hide)
