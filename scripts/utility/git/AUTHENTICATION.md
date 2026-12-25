# GitHub

## Authentication

### SSH Key

* Step 1. Check for an existing SSH key

  ```bash
  # Look for an id_ed25519.pub or id_rsa.pub file.
  ls -la ~/.ssh/
  ```

* Step 2. Generate an SSH key (if none exists)

  ```bash
  ssh-keygen -t ed25519 -C "you@example.com"
  # File path : press Enter to keep the default
  # Passphrase: enter one if you want, otherwise press Enter
  ```

* Step 3. Add the key to the SSH agent

  ```bash
  eval "$(ssh-agent -s)"
  ssh-add ~/.ssh/id_ed25519
  ```

* Step 4. Register the public key on GitHub

  ```bash
  # Copy the public key:
  cat ~/.ssh/id_ed25519.pub
  ```

  * Then register it on GitHub:
    * Open https://github.com/settings/ssh/new
    * Title: a name that identifies the machine (e.g. Ubuntu Desktop)
    * Key: paste the whole public key
    * Click Add SSH key

* Step 5. Test the connection

  ```bash
  ssh -T git@github.com

  # Output on success:
  # Hi <username>! You've successfully authenticated, but GitHub does not provide shell access.
  ```

* Note: using several GitHub accounts

  Give each account its own key and a `Host` alias in `~/.ssh/config`:

  ```text
  # Default account
  Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes

  # Second account — connect through the alias
  Host github-work
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_work
    IdentitiesOnly yes
  ```

  Without `IdentitiesOnly yes`, SSH may try the key of another account from the agent first.

  ```bash
  # Use the alias in place of github.com for repositories of the second account
  git clone git@github-work:<organization>/<repository>.git
  ```

### GPG Key

* Step 1. Check for an existing GPG key

  ```bash
  # Check that GnuPG is installed (2.1 or later recommended)
  gpg --version

  # List secret keys (no output → go to Step 2)
  gpg --list-secret-keys --keyid-format=long

  # Example output:
  # sec   ed25519/3AA5C34371567BD2 2026-12-11 [SC]
  #       ...
  # uid                 [ultimate] Your Name <you@example.com>
  #
  # → 3AA5C34371567BD2 after the "/" is the key ID (<KEY_ID> below)
  ```

* Step 2. Generate a GPG key (if none exists)

  ```bash
  gpg --full-generate-key
  # Key type  : default (ECC, ed25519) or RSA 4096
  # Expiry    : setting one (e.g. 1y) is recommended — it can be extended, even after it has expired
  # Name/email: must match a verified email on GitHub for the "Verified" badge
  # Passphrase: always set one
  ```

* Step 3. Export the public key

  ```bash
  # <KEY_ID> is the key ID found in Step 1
  gpg --armor --export <KEY_ID>
  # Copy everything from -----BEGIN PGP PUBLIC KEY BLOCK-----
  # through -----END PGP PUBLIC KEY BLOCK-----.
  ```

  > Caution: `--export-secret-keys` prints the **secret key**. Register only the public key (`--export`) on GitHub.

* Step 4. Register the public key on GitHub

  * Open https://github.com/settings/gpg/new
  * Title: a name that identifies the machine (e.g. Ubuntu Desktop)
  * Key: paste the whole public key block
  * Click Add GPG key

* Step 5. Configure Git signing

  ```bash
  git config --global user.signingkey <KEY_ID>
  git config --global commit.gpgsign true   # sign every commit automatically
  git config --global tag.gpgsign true      # sign every tag automatically (optional)

  # Check that user.email matches the email on the GPG key
  git config --global user.email
  ```

  ```bash
  # When no passphrase prompt (pinentry) appears and signing fails with
  # "gpg failed to sign the data" (terminal / SSH / WSL sessions)
  echo 'export GPG_TTY=$(tty)' >> ~/.bashrc
  source ~/.bashrc
  ```

* Step 6. Test signing

  ```bash
  # Without commit.gpgsign, sign each commit explicitly with -S
  git commit -S -m "test: verify signed commit"

  # Local check: look for "Good signature from ..."
  git log --show-signature -1

  git push
  # Look for the "Verified" badge in the GitHub commit list
  ```

* Note: extending key expiry

  ```bash
  gpg --edit-key <KEY_ID>
  # gpg> expire   → enter the new validity period
  # gpg> save
  # Then repeat Steps 3–4 to update the public key on GitHub.
  ```
