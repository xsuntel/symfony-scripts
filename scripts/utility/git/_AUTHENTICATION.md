# GitHub

## Authentication

### SSH Key

* Step 1. 기존 SSH 키 확인

  ```bash
  # id_ed25519.pub 또는 id_rsa.pub 파일이 있는지 확인합니다.
  ls -la ~/.ssh/
  ```

* Step 2. SSH 키 생성 (없을 경우)

  ```bash
  ssh-keygen -t ed25519 -C "rlim@xsun.ai"
  # 파일 경로: 기본값 그대로 Enter
  # passphrase: 원하는 경우 입력, 없으면 Enter
  ```

* Step 3. SSH Agent에 키 등록

  ```bash
  eval "$(ssh-agent -s)"
  ssh-add ~/.ssh/id_ed25519
  ```

* Step 4. 공개키를 GitHub에 등록

  ```bash
  # 공개키 내용을 복사합니다:
  cat ~/.ssh/id_ed25519.pub
  ```

  * 그 후 GitHub에 등록합니다:
    * https://github.com/settings/ssh/new 접속
    * Title: 구분용 이름 (예: Ubuntu Desktop)
    * Key: 복사한 공개키 전체 붙여넣기
    * Add SSH key 클릭

* Step 5. 연결 테스트

  ```bash
  ssh -T git@github.com

  # 성공 시 출력:
  # Hi <username>! You've successfully authenticated, but GitHub does not provide shell access.
  ```

* 참고: 여러 GitHub 계정 사용 시

  ```bash
  ~/.ssh/config 파일로 계정별 키를 구분할 수 있습니다:

  Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/id_ed25519
  ```

### GPG Key

* Step 1. 기존 GPG 키 확인

  ```bash
  # GnuPG 설치 여부 확인 (2.1 이상 권장)
  gpg --version

  # 비밀키 목록 확인 (출력이 없으면 Step 2로)
  gpg --list-secret-keys --keyid-format=long

  # 출력 예:
  # sec   ed25519/3AA5C34371567BD2 2026-12-11 [SC]
  #       ...
  # uid                 [ultimate] Ryan Lim <rlim@xsun.ai>
  #
  # → "/" 뒤의 3AA5C34371567BD2 가 키 ID (이하 <KEY_ID>)
  ```

* Step 2. GPG 키 생성 (없을 경우)

  ```bash
  gpg --full-generate-key
  # 키 종류   : 기본값(ECC, ed25519) 또는 RSA 4096 선택
  # 유효 기간 : 1y 등 만료 기한 설정 권장 (만료 후 연장 가능)
  # 이름/이메일: GitHub에 등록·인증된(verified) 이메일과 동일해야 "Verified" 표시
  # passphrase: 반드시 설정
  ```

* Step 3. 공개키 내보내기

  ```bash
  # <KEY_ID> 는 Step 1 에서 확인한 키 ID
  gpg --armor --export <KEY_ID>
  # -----BEGIN PGP PUBLIC KEY BLOCK----- 부터
  # -----END PGP PUBLIC KEY BLOCK----- 까지 전체를 복사합니다.
  ```

  > 주의: `--export-secret-keys` 는 **비밀키**를 출력합니다. GitHub에는 공개키(`--export`)만 등록합니다.

* Step 4. 공개키를 GitHub에 등록

  * https://github.com/settings/gpg/new 접속
  * Title: 구분용 이름 (예: Ubuntu Desktop)
  * Key: 복사한 공개키 블록 전체 붙여넣기
  * Add GPG key 클릭

* Step 5. Git 서명 설정

  ```bash
  git config --global user.signingkey <KEY_ID>
  git config --global commit.gpgsign true   # 모든 커밋 자동 서명
  git config --global tag.gpgsign true      # 모든 태그 자동 서명 (선택)

  # user.email 이 GPG 키의 이메일과 같은지 확인
  git config --global user.email
  ```

  ```bash
  # passphrase 입력창(pinentry)이 뜨지 않고
  # "gpg failed to sign the data" 오류가 나는 경우 (터미널/SSH/WSL 환경)
  echo 'export GPG_TTY=$(tty)' >> ~/.bashrc
  source ~/.bashrc
  ```

* Step 6. 서명 테스트

  ```bash
  # commit.gpgsign 미설정 시 -S 로 커밋마다 명시 서명
  git commit -S -m "test: verify signed commit"

  # 로컬 검증: "Good signature from ..." 출력 확인
  git log --show-signature -1

  git push
  # GitHub 커밋 목록에서 "Verified" 배지 확인
  ```

* 참고: 키 만료 연장

  ```bash
  gpg --edit-key <KEY_ID>
  # gpg> expire   → 새 유효 기간 입력
  # gpg> save
  # 이후 Step 3~4 를 반복해 GitHub의 공개키를 갱신합니다.
  ```
