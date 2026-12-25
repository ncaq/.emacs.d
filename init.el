;; -*- lexical-binding: t -*-

;;; package管理システムの初期設定

;; package.el
(customize-set-variable
 'package-archives
 '(("melpa" . "https://melpa.org/packages/")
   ("nongnu" . "https://elpa.nongnu.org/nongnu/")
   ("gnu" . "https://elpa.gnu.org/packages/")))
(package-initialize)

;; leaf.el
(eval-and-compile
  (unless (package-installed-p 'leaf)
    (package-refresh-contents)
    (package-install 'leaf))
  (leaf leaf-keywords
    :ensure t
    :init
    ;; optional packages if you want to use :hydra, :el-get, :blackout,,,
    (leaf blackout
      :ensure t)
    (leaf diminish
      :ensure t)
    :config
    ;; initialize leaf-keywords.el
    (leaf-keywords-init)))

(leaf leaf-tree
  :ensure t)
(leaf leaf-convert
  :ensure t)

(leaf cus-edit
  :doc
  "init.elに自動的に書き込ませない。
  書き出し先は雑に決定している。
  基本的に書き出さないで良いが、
  稀にGUIなどから値を設定したいときがあるかもしれないので/dev/nullにはしないでいる。"
  :custom `((custom-file . ,(locate-user-emacs-file "custom.el")))) ;

(leaf package
  :init
  (defun package-menu-mode-setup ()
    "パッケージ名の幅を広く取る。"
    (setf (cadr (aref tabulated-list-format 0)) 50))
  :hook (package-menu-mode-hook . package-menu-mode-setup))

(leaf server
  :doc "二重起動の可能性を減らすために早めにserverは起動します。"
  :global-minor-mode t)

(leaf f
  :ensure t
  :require t
  :defun
  f-file?
  f-read-text
  :config
  (defconst system-type-wsl
    (let ((osrelease-file "/proc/sys/kernel/osrelease"))
      (and (eq system-type 'gnu/linux)
           (f-file? osrelease-file)
           (string-match-p "WSL" (f-read-text osrelease-file))))
    "EmacsがWSLで動いているか?"))

(leaf envrc
  :ensure t
  :global-minor-mode envrc-global-mode)

(leaf startup
  :custom
  (inhibit-startup-screen . t) ; スタートアップ画面を出さない
  (mail-host-address . "ncaq.net")) ; これで`user-mail-address'も設定されます

;;; 設定からある程度独立した定義

(leaf ncaq-emacs-utils
  :vc (:url "https://github.com/ncaq/ncaq-emacs-utils")
  :require t)

(defun open-home ()
  (interactive)
  (find-file "~/"))

(defun open-desktop ()
  (interactive)
  (find-file "~/Desktop/"))

(defun open-ncaq-entry ()
  (interactive)
  (find-file "~/Desktop/www.ncaq.net/site/entry/"))

(defun open-ncaq-entry-current-time ()
  (interactive)
  (find-file
   (concat
    "~/Desktop/www.ncaq.net/site/entry/"
    (format-time-string "%Y-%m-%d-%H-%M-%S" (current-time))
    ".md")))

(defun open-document ()
  (interactive)
  (find-file "~/Documents/"))

(defun open-document-current ()
  (interactive)
  (let ((find-file-visit-truename t))
    (find-file "~/Documents/current/")))

(defun open-downloads ()
  (interactive)
  (find-file "~/Downloads/"))

(defun open-dotfiles ()
  (interactive)
  (find-file "~/dotfiles/"))

(defun open-google-drive ()
  (interactive)
  (find-file "~/GoogleDrive/"))

(defun open-coding-agent-work ()
  "Open the coding agent work directory."
  (interactive)
  (find-file (expand-file-name "coding-agent-work" (getenv "XDG_RUNTIME_DIR"))))

(defun open-win-downloads ()
  (interactive)
  (find-file "~/WinDownloads/"))

(defun open-win-home ()
  (interactive)
  (find-file "~/WinHome/"))

;;; Dvorak設定をするための関数達

(defun reverse-cons (c)
  "consセル、つまりpairをswap。"
  (cons (cdr c) (car c)))

(defun trans-bind (key-map key-pair)
  "(入れ替え先のキー, 再設定するコマンド)を生成。"
  (cons (kbd (car key-pair)) (command-or-nil (lookup-key key-map (kbd (cdr key-pair))))))

(defun command-or-nil (symbol)
  "対象がコマンドでない場合はnilを返す。"
  (when (commandp symbol)
    symbol))

(defun swap-set-key (key-map key-pairs)
  "key-pairsのデータに従ってキーを入れ替える。"
  (mapc
   (lambda (kc)
     (when (or (cdr kc) (lookup-key key-map (car kc)))
       ;; 無駄に`nil'を増やさないように、
       ;; 新規コマンドが`nil'で挿入先キーマップのコマンドも`nil'ならキーを挿入しない。
       (define-key key-map (car kc) (cdr kc))))
   (mapcar
    (lambda (kp) (trans-bind key-map kp)) (append key-pairs (mapcar 'reverse-cons key-pairs)))))

(defconst qwerty-dvorak '(("b" . "h") ("f" . "s") ("p" . "t"))
  "htnsbf形式のために標準的に入れ替える必要があるキー。")

(defun prefix-key-pair (from-prefix to-prefix key-pair)
  "プレフィクス付きの入れ替えキーペアを作る。"
  (cons (concat from-prefix (car key-pair)) (concat to-prefix (cdr key-pair))))

(defun dvorak-set-key (key-map)
  "標準的なモードをhtnsbf形式にする。"
  (let ((prefixes
         '(("" . "")
           ("C-" . "C-")
           ("M-" . "M-")
           ("C-M-" . "C-M-")
           ("C-c C-" . "C-c C-")
           ("M-g M-" . "M-g M-"))))
    (mapc
     (lambda (pp)
       (swap-set-key
        key-map (mapcar (lambda (kp) (prefix-key-pair (car pp) (cdr pp) kp)) qwerty-dvorak)))
     prefixes)))

(defun dvorak-set-key-prog (key-map)
  "prog-modeベースのマップに対して入れ替えを設定する。"
  (swap-set-key key-map '(("M-h" . "C-x p") ("C-M-h" . "C-x d")))
  (mapc
   (lambda (key)
     (when (lookup-key key-map key)
       (define-key key-map (kbd key) 'nil)))
   '("C-o" "M-b" "C-M-b" "C-q" "M-q" "C-M-q"))
  (dvorak-set-key key-map))

;;; Dvorak設定をするだけのコード

(dvorak-set-key global-map)
(swap-set-key global-map '(("M-g p" . "M-g t")))

;; minibuffer-local-map is a variable defined in `C source code'.
(dvorak-set-key-prog minibuffer-local-map)

(leaf isearch
  :bind
  (:isearch-mode-map
   ("C-b" . isearch-delete-char) ("M-b" . isearc-del-char) ("M-m" . isearch-exit-previous))
  :config (dvorak-set-key-prog isearch-mode-map))

(leaf popup
  :ensure t
  ;; 何故か`popup-close'などは`interactive'ではないため自前で書いて強制的に書き換える
  ;; 何故`interactive'じゃないのに動くんでしょう…
  :bind
  (:popup-menu-keymap
   ("C-f" . popup-isearch)
   ("C-b" . nil)
   ("C-p" . nil)
   ("C-t" . popup-previous)
   ("C-s" . popup-open)))

(leaf compile
  :after t
  :defvar
  compilation-minor-mode-map
  compilation-mode-map
  compilation-shell-minor-mode-map
  :config
  (dvorak-set-key-prog compilation-minor-mode-map)
  (dvorak-set-key-prog compilation-mode-map)
  (dvorak-set-key-prog compilation-shell-minor-mode-map))

(leaf hexl
  :bind
  (:hexl-mode-map
   ("C-t" . nil) ; undefinedを無効化する
   ("M-g" . nil) ([remap quoted-insert] . hexl-quoted-insert))
  :config (dvorak-set-key-prog hexl-mode-map))

(leaf info
  :after t
  :config (dvorak-set-key-prog Info-mode-map))
(leaf prog-mode
  :after t
  :config (dvorak-set-key-prog prog-mode-map))

(leaf rect
  :after t
  :defvar rectangle-mark-mode-map
  :config (dvorak-set-key-prog rectangle-mark-mode-map))

(leaf diff-mode
  :after t
  :defvar diff-mode-map
  :config (dvorak-set-key-prog diff-mode-map))
(leaf doc-view
  :after t
  :defvar doc-view-mode-map
  :config (dvorak-set-key-prog doc-view-mode-map))
(leaf help-mode
  :after t
  :defvar help-mode-map
  :config (dvorak-set-key-prog help-mode-map))
(leaf make-mode
  :after t
  :defvar makefile-mode-map
  :config (dvorak-set-key-prog makefile-mode-map))
(leaf pascal
  :after t
  :defvar pascal-mode-map
  :config (dvorak-set-key-prog pascal-mode-map))
(leaf rst
  :after t
  :defvar rst-mode-map
  :config (dvorak-set-key-prog rst-mode-map))

;;; global-set-key

(leaf *global-set-key
  :leaf-autoload nil
  :bind
  ("<tab>" . indent-for-tab-command) ; <tab>に何かしらを割り当てることでC-iと別扱いになります

  ("C-'" . mc/mark-all-dwim)
  ("C-+" . text-scale-increase)
  ("C-," . off-input-method)
  ("C--" . text-scale-decrease)
  ("C-." . on-input-method)
  ("C-=" . text-scale-reset)
  ("C-^" . dired-jump)
  ("C-a" . smart-move-beginning-of-line)
  ("C-b" . backward-delete-char-untabify)
  ("C-i" . indent-whole-buffer)
  ("C-j" . helm-do-grep-ag-project-dir-or-fallback)
  ("C-m" . comment-indent-new-line)
  ("C-o" . helm-for-files-prefer-near)
  ("C-p" . other-window-fallback-split)
  ("C-q" . kill-current-buffer)
  ("C-u" . kill-whole-line)
  ("C-w" . kill-region-or-symbol-at-point)
  ("C-z" . nil)

  ("C-\\" . quoted-insert)

  ("C-S-b" . delete-whitespace-backward)
  ("C-S-d" . delete-whitespace-forward)
  ("C-S-m" . quoted-newline)

  ("M-'" . er/expand-region)
  ("M-/" . point-undo)
  ("M-?" . point-redo)
  ("M-b" . backward-kill-word)
  ("M-c" . help-command)
  ("M-j" . helm-do-grep-ag)
  ("M-l" . sort-dwim)
  ("M-m" . newline-under)
  ("M-n" . scroll-up-one)
  ("M-o" . helm-for-files-prefer-recentf)
  ("M-p" . other-window-backward)
  ("M-q" . delete-other-windows-force)
  ("M-r" . revert-buffer-safe-confirm)
  ("M-t" . scroll-down-one)
  ("M-u" . duplicate-dwim)
  ("M-w" . kill-ring-save-region-or-symbol-at-point)
  ("M-x" . helm-M-x)
  ("M-y" . helm-show-kill-ring)

  ("C-M-'" . mc/edit-lines)
  ("C-M-," . helm-imenu)
  ("C-M-;" . string-inflection-dwim-style-cycle)
  ("C-M-b" . backward-kill-sexp)
  ("C-M-d" . kill-sexp)
  ("C-M-l" . delete-duplicate-lines)
  ("C-M-m" . newline)
  ("C-M-o" . ibuffer)
  ("C-M-p" . split-window-dwim-and-other)
  ("C-M-q" . kill-buffer-and-window)
  ("C-M-w" . copy-to-register-@)
  ("C-M-y" . yank-register-@)

  ("C-M-S-q" . kill-file-or-dired-buffers)

  ("C-c '" . google-this)
  ("C-c ;" . align-regexp)
  ("C-c A" . open-win-downloads)
  ("C-c E" . open-ncaq-entry)
  ("C-c H" . open-win-home)
  ("C-c O" . open-dotfiles)
  ("C-c U" . open-document)
  ("C-c a" . open-downloads)
  ("C-c d" . docker)
  ("C-c e" . open-ncaq-entry-current-time)
  ("C-c g" . open-google-drive)
  ("C-c h" . open-home)
  ("C-c j" . rg)
  ("C-c o" . open-desktop)
  ("C-c p" . package-list-packages)
  ("C-c q" . quickrun)
  ("C-c r" . recentf-cleanup)
  ("C-c s" . customize-set-variable)
  ("C-c u" . open-document-current)
  ("C-c v" . envrc-allow)
  ("C-c w" . open-coding-agent-work)

  ("C-x d" . mark-defun)
  ("C-x g" . insert-random-uuid)
  ("C-x p" . mark-paragraph)
  ("C-x t" . insert-iso-datetime)
  ("C-x w" . mark-whole-word)
  ("C-x x" . mark-whole-sexp)

  ("C-c C-;" . align-space)

  ("C-x C-f" . helm-find-files)

  ("<help> c" . helpful-command)
  ("<help> w" . helm-man-woman)

  ("C-x <RET> u" . revert-buffer-with-coding-system-utf-8-unix)
  ("C-x <RET> s" . revert-buffer-with-coding-system-japanese-cp932-dos))

;;; History

(leaf recentf
  :custom
  ((recentf-max-saved-items . 2000)
   (recentf-exclude
    .
    '("\\.elc\\'"
      "\\.o\\'"
      "~\\'"
      "\\.file-backup/"
      "\\.undo-tree/"
      "EDITMSG"
      "PATH"
      "TAGS"
      "autoloads"))))

(leaf recentf-ext
  :ensure t
  :after docker-tramp
  :require t)
(leaf recentf-remove-sudo-tramp-prefix
  :ensure t
  :global-minor-mode t
  :blackout t)

(leaf savehist
  :global-minor-mode t)

(leaf desktop
  :global-minor-mode desktop-save-mode
  :defvar desktop-minor-mode-table
  :custom
  (desktop-globals-to-save . nil)
  (desktop-restore-frames . nil))

(leaf save-place-mode
  :global-minor-mode t)

(leaf files
  :defvar auto-save-file-dir
  :pre-setq `(auto-save-file-dir . ,(concat user-emacs-directory "auto-save-file/"))
  :custom
  ;; バックアップ先をカレントディレクトリから変更
  (backup-directory-alist . `(("." . ,(concat user-emacs-directory "file-backup/"))))
  ;; askだと件数を超えた自動削除時時に一々聞いてくるのでtに変更
  (delete-old-versions . t)
  ;; backupに新しいものをいくつ残すか
  (kept-new-versions . 10)
  ;; 複数バックアップ
  (version-control . t)
  ;; 自動保存ファイルを同じディレクトリに作らない
  (auto-save-file-name-transforms . `((".*" ,auto-save-file-dir t)))
  :config
  (unless (file-directory-p auto-save-file-dir)
    (make-directory auto-save-file-dir)))

(leaf tramp
  :custom
  ;; バックアップファイルをroot絡みでも自動許可する。
  (tramp-allow-unsafe-temporary-files . t))

(leaf filelock
  :custom
  ;; ロックファイルを作るとディレクトリを監視するツールが誤動作することがあるため、
  ;; ロックファイルを作らないようにします。
  (create-lockfiles . nil))

;;; テキストなどの見た目

(leaf *font
  :init
  (defun font-setup ()
    (set-face-attribute 'default nil
                        :family "FirgeNerd Console"
                        ;; 2画面分割でだいたい横100文字を表示できる、
                        ;; 出来るだけ大きめのフォントサイズにします。
                        ;; フルHDと4K(144 dpi)を想定します。
                        :height
                        (if (<= (frame-pixel-width) 1920)
                            ;; フルHDで横100文字を表示できるギリギリのサイズ。
                            130
                          ;; 4K(144 dpi)ならもう少し大きくしても余裕がありますが、
                          ;; 縦幅もそれなりに取りたいので控えめなサイズ。
                          150))
    (set-fontset-font t 'unicode (font-spec :name "FirgeNerd Console") nil 'append)
    (unless (eq system-type 'darwin)
      (set-fontset-font t '(#x1F000 . #x1FAFF) (font-spec :name "Noto Color Emoji") nil 'append)))
  ;; `frame-pixel-width'がフレーム作成後でないと実用的な値を返さないので、
  ;; 初期化後にフォントサイズを設定します。
  :hook (window-setup-hook . font-setup))

;; シンタックスハイライトをグローバルで有効化
(leaf font-core
  :config (global-font-lock-mode 1))

;; テーマを読み込む
(leaf modus-themes
  :ensure t
  :custom
  (modus-themes-italic-constructs . t)
  (modus-themes-bold-constructs . t)
  (modus-themes-headings
   . '((1 . (rainbow bold 1.3)) (2 . (rainbow bold 1.2)) (t . (rainbow bold 1.1))))
  (modus-themes-completions . '((matches . (extrabold intense)) (selection . (semibold accented))))
  (modus-themes-prompts . '(bold intense))
  :config (load-theme 'modus-vivendi t))

(leaf display-fill-column-indicator
  :doc
  "`fill-column'基準で縦線を表示して改行を促します。
editorconfigと自動連携します。
`global-display-fill-column-indicator-mode'ではなく、
テキスト編集っぽいモードのhookで個別に有効化します。
テキスト編集時ではない時、
例えばリスト選択の提示時などでは表示されてほしくないためです。"
  :init
  (defun turn-on-display-fill-column-indicator ()
    "`display-fill-column-indicator'を有効にします。
`display-fill-column-indicator--turn-on'は内部関数なのでこちらをhookに登録します。"
    (unless (or (minibufferp) (and (daemonp) (null (frame-parameter nil 'client))))
      (display-fill-column-indicator-mode 1)))
  :hook ((conf-mode-hook prog-mode-hook text-mode-hook) . turn-on-display-fill-column-indicator)
  :setq-default
  ;; `fill-column'のグローバルデフォルト値を100にします。
  ;; 明示設定のないバッファで適用されます。
  ;; どこかで設定されている70や80と言った値はあまりにも狭すぎて、
  ;; 現代では不合理です。
  ;; かと言って120幅はフルHD画面を二分割したぐらいでちょっとはみ出るので、
  ;; ちょうどよい100幅にします。
  ;; `buffer.c'での定義なので適切な場所があまりないので関係性を考えてここに定義。
  (fill-column . 100)
  ;; `standard-value'も変更して変更された時に分かりやすいようにします。
  ;; `setq-default'だけだとOriginal Valueが変更されません。
  :config (put 'fill-column 'standard-value '(100)))

;; 以下の順番で読み込まないと正常に動かなかった
;; rainbow-delimiters -> rainbow-mode

;; 括弧の対応を色対応でわかりやすく
(leaf rainbow-delimiters
  :ensure t
  :hook prog-mode-hook)

;; 色コードを可視化
(leaf rainbow-mode
  :ensure t
  :hook
  css-mode-hook
  emacs-lisp-mode-hook
  hamlet-mode-hook
  help-mode-hook
  js-ts-mode-hook
  json-mode-hook
  jsonc-mode-hook
  lisp-mode-hook
  sass-mode-hook
  scss-mode-hook
  tsx-ts-mode-hook
  typescript-ts-mode-hook
  web-mode-hook)

;; カットペーストなど挿入削除時にハイライト
(leaf volatile-highlights
  :ensure t
  :global-minor-mode t
  :blackout t)

;; 置換の動きを可視化
(leaf anzu
  :ensure t
  :global-minor-mode global-anzu-mode
  :blackout t
  :bind
  ([remap query-replace] . anzu-query-replace)
  ([remap query-replace-regexp] . anzu-query-replace-regexp))

;;; toolkit

(leaf fns
  :doc "プロンプトの単純化。"
  :custom
  (menu-prompting . nil) ;; メニューによるプロンプトを無効化
  (use-dialog-box . nil) ;; ダイアログボックスでの質問を無効化
  (use-file-dialog . nil) ;; ファイル選択ダイアログを無効化
  (use-short-answers . t)) ;; yes/noの質問をy/nで答えられるように短縮

(leaf frame
  :doc "全画面化。"
  :init
  (eval-and-compile
    (defun frame-maximized ()
      "画面を全画面化する(not fullscreen)。
`toggle-frame-maximized'のトグルじゃないバージョン。"
      (interactive)
      (set-frame-parameter nil 'fullscreen 'maximized)))
  :config
  ;; 非デーモンモードの場合にも、起動時にフレームを最大化します。
  (frame-maximized)
  ;; デーモンモードでは起動時にフレームが存在しないため、
  ;; `default-frame-alist'で新規フレーム作成時に最大化します。
  (add-to-list 'default-frame-alist '(fullscreen . maximized)))

(leaf image-file
  :global-minor-mode auto-image-file-mode)

(leaf bindings
  :setq
  ;; ((ファイル名 or バッファ名) モード一覧)
  (frame-title-format
   . '(:eval (list "emacs " (or (buffer-file-name) (buffer-name)) " " mode-line-modes)))
  ;; mode-line line and column and sum char numbar
  (mode-line-position
   .
   '(:eval
     (list
      ;;; 行の情報。
      "l"
      ;; 現在のポイントの行番号。
      "%l"
      ;; セパレータ。
      "/"
      ;; バッファの総行数。
      (number-to-string (count-lines (point-min) (point-max)))
      ;;; 列の情報。
      " c"
      ;; 現在のポイントの列番号。
      ;; `current-column'は全角文字を2幅でタブを設定された幅として計算するため、
      ;; `fill-column'や`display-fill-column-indicator'の基準と一致します。
      (number-to-string (current-column))
      ;; セパレータ。
      "/"
      ;; 現在のポイントの列の総文字数。
      ;; こちらも`current-column'と同じ表示幅基準で行末までの幅を計算します。
      (number-to-string
       (save-excursion
         (end-of-line)
         (current-column)))
      ;;; 文字数の情報。
      " s"
      ;; 現在のポイントまでの文字数。
      (number-to-string (point))
      ;; セパレータ。
      "/"
      ;; バッファの総文字数。
      "%i"))))

;; バッファの名前にディレクトリ名を付けることでユニークになりやすくする
(leaf uniquify
  :require t
  :custom (uniquify-buffer-name-style . 'forward))

;;; Emacs同梱パッケージの小さな設定

(leaf *c-source-code
  :custom
  (delete-by-moving-to-trash . t) ; ごみ箱を有効
  (indent-tabs-mode . nil) ; インデントをスペースで行う
  (message-log-max . 100000) ; メッセージをたくさん残す
  (read-buffer-completion-ignore-case . t) ; バッファ名の大文字と小文字を区別しない
  (read-file-name-completion-ignore-case . t) ; ファイル名の大文字と小文字を区別しない
  (read-process-output-max . 3145728) ; プロセスから一度に3MBほどまで読み込む量を増やす
  (ring-bell-function . #'ignore) ; ビープ音を消す
  (scroll-conservatively . 1) ; 最下段までスクロールした時のカーソルの移動量を減らす
  (scroll-margin . 5) ; 最下段までスクロールしたという判定を伸ばす
  `(user-full-name . ,(user-login-name))) ; `NAME'が`hostname'と同じ値になってしまう環境への対応

(leaf autorevert
  :doc "自動再読込。"
  :global-minor-mode global-auto-revert-mode)

(leaf comint
  :doc
  "`C-m'は改行に割り当てて、`C-<return>'で送信。
日本語圏だと`C-m'を変換確定にも使っているので誤爆しやすい。
本当は`<return>'を改行に割り当てたかったが、
Emacsでは`C-m'と`RET'を同一に扱うためうまく振り分けるのが困難。"
  :after t
  :defvar comint-mode-map
  :bind (:comint-mode-map ("C-<return>" . comint-send-input) ("C-m" . newline))
  :config (dvorak-set-key-prog comint-mode-map))

(leaf executable
  :doc "スクリプトに実行権限を自動で付加。"
  :hook (after-save-hook . executable-make-buffer-file-executable-if-script-p))

(leaf files
  :custom
  ;; ファイルを保存する時に自動的に最後に改行を入れます。
  ;; POSIXのテキストファイルの規定を守ります。
  (require-final-newline . t))

(leaf indent
  :doc "標準インデント値を設定。"
  :custom (standard-indent . 2))

(leaf simple
  :custom
  (blink-matching-paren . nil) ; 括弧移動無効
  (kill-ring-max . 600)) ; メモリに余裕があるのでクリップボードの履歴数を増やします

(leaf smie
  :config
  ;; SMIEを使うモードのインデントをファイルごとに編集されても良いようにします。
  (add-to-list 'safe-local-variable-values '(smie-indent-basic . 2)))

(leaf novice
  :custom
  ;; 初心者向けに無効設定がされたコマンドの起動時の警告をなくすことで実質無効化されなくします。
  (disabled-command-function . nil))

(leaf vc-hooks
  ;; 常にシンボリックリンクを辿ります。
  :custom (vc-follow-symlinks . t))

(leaf warnings
  :custom
  ; 警告はエラーレベルでないとポップアップ表示しない。
  (warning-minimum-level . :error))

;;; クリップボード

(leaf select
  :custom (select-enable-clipboard . t)) ; クリップボードをX11と共有

(leaf *wl-clipboard
  :leaf-autoload nil
  :when (featurep 'pgtk)
  :init
  ;; Wayland向けにwl-clipboard連携でシステムとクリップボードを共有します。
  (defvar wl-copy-process nil
    "wl-copy process")
  (defun wl-copy (text)
    (setq wl-copy-process
          (make-process
           :name "wl-copy"
           :buffer nil
           :command '("wl-copy" "-f" "-n")
           :connection-type 'pipe
           :noquery t))
    (process-send-string wl-copy-process text)
    (process-send-eof wl-copy-process))
  (defun wl-paste ()
    (if (and wl-copy-process (process-live-p wl-copy-process))
        nil ; should return nil if we're the current paste owner
      (shell-command-to-string "wl-paste -n | tr -d \r")))
  :custom
  (interprogram-cut-function . 'wl-copy) ; cutをwl-copyに任せる
  (interprogram-paste-function . 'wl-paste)) ; pasteをwl-pasteに任せる

;;; 操作補助

(leaf dired
  :custom
  (dired-auto-revert-buffer . t) ; diredの自動再読込
  (dired-dwim-target . t) ; コピーなどを行う時に隣のバッファを対象にする
  (dired-isearch-filenames . t) ; isearchの対象をファイル名のみにする
  (dired-recursive-copies . 'always) ; 聞かずに再帰的コピー
  (dired-recursive-deletes . 'always) ; 聞かずに再帰的削除
  `(dired-listing-switches
    .
    ,(concat
      "-Fhval"
      (when (string-prefix-p "gnu" (symbol-name system-type))
        " --group-directories-first")))
  :bind
  (:dired-mode-map
   ("C-o" . nil)
   ("C-p" . nil)
   ("M-o" . nil)
   ("C-^" . dired-jump)
   ("C-c C-t" . wdired-change-to-wdired-mode))
  :config (dvorak-set-key-prog dired-mode-map))

(leaf helm
  :ensure t
  :require
  t
  helm-x-files
  :global-minor-mode t
  :blackout t
  :custom
  ;; モードを短縮する基準
  (helm-buffer-max-len-mode . 25)
  ;; デフォルトはファイル名を短縮する区切りが20
  (helm-buffer-max-length . 50)
  ;; helm-find-filesにrecentfを使用する
  (helm-ff-file-name-history-use-recentf . t)
  ;; ウインドウ全体に表示
  (helm-full-frame . t)
  ;; `helm-for-files'を多用するためソースは`helm-next-line'などで移動したい。
  (helm-move-to-line-cycle-in-source . nil)
  :defvar
  helm-source-buffers-list
  helm-for-files-preferred-list
  :defun helm-make-source
  :init
  (defun helm-for-files-prefer-recentf ()
    "recentfを優先する`helm-for-files'。"
    (interactive)
    (unless helm-source-buffers-list
      (setq helm-source-buffers-list (helm-make-source "Buffers" 'helm-source-buffers)))
    (let ((helm-for-files-preferred-list
           '(helm-source-buffers-list helm-source-recentf helm-source-ls-git helm-source-locate)))
      (helm
       :sources helm-for-files-preferred-list
       :buffer "*helm for files*"
       :ff-transformer-show-only-basename nil)))
  (defun helm-for-files-prefer-near ()
    "git管理下など近い場所のファイルを優先する`helm-for-files'。"
    (interactive)
    (unless helm-source-buffers-list
      (setq helm-source-buffers-list (helm-make-source "Buffers" 'helm-source-buffers)))
    (let ((helm-for-files-preferred-list
           '(helm-source-buffers-list helm-source-ls-git helm-source-recentf helm-source-locate)))
      (helm
       :sources helm-for-files-preferred-list
       :buffer "*helm for files*"
       :ff-transformer-show-only-basename nil)))
  :bind
  (:helm-map
   ("C-M-b" . nil)
   ("C-b" . nil)
   ("C-h" . nil)
   ("C-s" . nil)
   ("M-b" . nil)
   ("M-s" . nil)
   ("C-p" . helm-toggle-resplit-and-swap-windows)
   ("C-t" . helm-previous-line)
   ("<tab>" . helm-select-action))
  :config
  (leaf helm-buffers
    :bind (:helm-buffer-map ("C-s" . nil))
    :defvar helm-boring-buffer-regexp-list
    :config
    (mapc
     (lambda (regex) (add-to-list 'helm-boring-buffer-regexp-list (concat "^\\*" regex "\\*\\'")))
     '("Flycheck errors"
       "Copilot-chat-list"
       "Flymake log"
       "WoMan-Log"
       "copilot events"
       "copilot-language-server-log"
       "envrc"
       "gh-copilot-chat-claude-stderr"
       "gh-copilot-chat-curl-stderr"
       "gh-copilot-chat-shell-maker-temp.*"
       "nixfmt"
       "prettier.+"
       "sweep Messages"
       "tramp.+"
       "vc"

       ".+ls\\(::stderr\\)?"
       ".+lsp\\(::stderr\\)?"
       "eslint\\(::stderr\\)?"
       "lsp-.+\\(::stderr\\)?"
       "marksman\\(::stderr\\)?"
       "nix-nil\\(::stderr\\)?"
       "pyright\\(::stderr\\)?")))
  (leaf helm-files
    :bind (:helm-find-files-map ("C-s" . nil)))
  (leaf helm-types
    :bind (:helm-generic-files-map ("C-s" . nil)))
  (leaf helm-grep
    :custom
    ;; ripgrepは自動認識されるが、オプションを少し追加。
    `(helm-grep-ag-command
      .
      ,(string-join '("rg"
                      "--color=always"
                      "--smart-case"
                      "--search-zip"
                      "--no-heading"
                      "--line-number"
                      "--type-not=svg" ; SVGはXMLなので検索してしまいますが有用ではないので。
                      "--hidden" ; デフォルトでhiddenは`.gitignore'を尊重します。
                      "--glob '!.git'" ; hiddenを有効にすると`.git'も対象になってしまいます。
                      "--sort=path" ; ソート順を安定させます。
                      "%s -- %s %s")
                    " "))
    ;; 検索結果でファイル名だけではなくパスも表示する。
    (helm-grep-file-path-style . 'absolute)
    :defun
    project-root
    helm-grep-ag
    :init
    (eval-and-compile
      (defun helm-do-grep-ag-project-dir (arg)
        "プロジェクトディレクトリ以下のファイルを対象に`helm-do-grep-ag'検索を行う。"
        (interactive "P")
        (helm-grep-ag (expand-file-name (project-root (project-current))) arg))
      (defun helm-do-grep-ag-project-dir-or-fallback (arg)
        "`helm-do-grep-ag-project-dir' OR `helm-do-grep-ag'."
        (interactive "P")
        (let ((in-project
               (ignore-errors
                 (project-root (project-current)))))
          (if in-project
              (helm-do-grep-ag-project-dir arg)
            (helm-do-grep-ag arg)))))
    :advice (:before helm-grep-action (lambda (&rest _ignored) (xref-push-marker-stack))))
  (leaf helm-descbinds
    :ensure t
    :global-minor-mode t)
  (leaf helm-ls-git
    :ensure t
    :require t
    :defvar
    helm-ls-git-rebase-todo-mode-map
    helm-source-ls-git
    helm-source-ls-git-buffers
    helm-source-ls-git-status
    :defun
    helm-ls-git-build-buffers-source
    helm-ls-git-build-git-status-source
    helm-ls-git-build-ls-git-source
    :config
    ;; git-commmit.elなど特化型のものが存在するためバッファ向けのモードは不要。
    (setq auto-mode-alist
          (cl-remove-if
           (lambda (pair)
             (member (cdr pair) '(helm-ls-git-commit-mode helm-ls-git-rebase-todo-mode)))
           auto-mode-alist))
    ;; helm-for-filesで出力するのには手動初期化が必要。
    (setq
     helm-source-ls-git-status (helm-ls-git-build-git-status-source)
     helm-source-ls-git (helm-ls-git-build-ls-git-source)
     helm-source-ls-git-buffers (helm-ls-git-build-buffers-source))
    (swap-set-key helm-ls-git-rebase-todo-mode-map '(("M-p" . "M-t")))))

(leaf ibuffer
  :custom
  `(ibuffer-formats
    .
    '((mark modified read-only " " (name 60 30) " " (size 6 -1) " " (mode 16 16) " " filename)
      (mark " " (name 60 -1) " " filename))) ; 幅を大きくする
  :bind (:ibuffer-mode-map ("C-o" . nil) ("C-t" . nil) ("M-g" . nil))
  :after t
  :defvar ibuffer-mode-map
  :config (dvorak-set-key-prog ibuffer-mode-map))

(leaf man
  :custom
  (Man-notify-method . 'bully) ; Manページを現在のウィンドウで表示
  (Man-width-max . nil) ; Manページのwidthの最大幅を除去
  :after t
  :defvar Man-mode-map
  :config (dvorak-set-key-prog Man-mode-map))

(leaf ediff
  :custom
  (ediff-split-window-function . 'split-window-horizontally) ; ediffでウィンドウを横分割
  (ediff-window-setup-function . 'ediff-setup-windows-plain)) ; ediffにframeを生成させない

(leaf auto-sudoedit
  :ensure t
  :global-minor-mode t
  :blackout t)

;;; ジャンプ

(leaf browse-url
  :doc "WSLの場合のURLへの紐付けをラップする。"
  :when system-type-wsl
  :custom
  (browse-url-generic-program . "wslview") ; WSL向けのブラウザ起動コマンド
  (browse-url-browser-function . 'browse-url-generic) ; URLを開く挙動のデフォルトを指定
  :config
  ;; xdg-openのデスクトップ環境の特定挙動にはWayland環境かどうかが影響するので、
  ;; WSLではxorg環境と違ってWaylandではWindows側のコマンドを開いてくれません。
  ;; 明示的に環境変数に設定することでxdg-openの最後のフォールバックとして確定させて、
  ;; Wayland環境でもEmacs内部からxdg-openに依存したブラウザ起動を利用できようにします。
  (setenv "BROWSER" browse-url-generic-program))

(leaf google-this
  :ensure t)

(leaf rg
  :ensure t
  :after t
  :defvar rg-mode-map
  :config
  (dvorak-set-key-prog rg-mode-map)
  (swap-set-key rg-mode-map '(("M-P" . "M-T"))))

(leaf smart-jump
  :ensure t
  :custom
  (smart-jump-find-references-fallback-function . 'smart-jump-find-references-with-rg)
  (smart-jump-refs-key . "C-M-.")
  :bind
  ("M-." . smart-jump-go)
  ("M-," . smart-jump-back)
  ("C-M-." . smart-jump-references))

;;; 補完

(leaf company
  :ensure t
  :global-minor-mode global-company-mode
  :blackout t
  :custom
  (company-dabbrev-code-other-buffers . 'all)
  (company-dabbrev-downcase . nil)
  (company-dabbrev-other-buffers . 'all)
  (company-idle-delay . nil) ; companyの自動補完は少し鬱陶しいので無効化します。
  :bind
  (:company-mode-map ("<C-iso-lefttab>" . company-dabbrev) ("C-<tab>" . company-complete))
  (:company-active-map
   ("<backtab>" . company-select-previous)
   ("<tab>" . company-complete-common-or-cycle)
   ("C-h" . nil)
   ("M-g" . nil)
   ("M-h" . nil))
  :defvar
  company-backends
  company-search-map
  :config (dvorak-set-key-prog company-active-map)
  ;; company-search-mapの入力をそのまま受け付ける特殊性に対応するワークアラウンド。
  (define-key company-search-map (kbd "C-c") nil)
  (dvorak-set-key company-search-map))

(leaf yasnippet
  :ensure t
  :global-minor-mode yas-global-mode
  :blackout yas-minor-mode
  :defun
  yas-expand-snippet
  yas-lookup-snippet
  :bind
  (:yas-minor-mode-map
   ("<tab>" . nil) ("TAB" . nil) ("C-c C-y" . company-yasnippet) ("M-z" . yas-insert-snippet))
  :config
  (leaf yasnippet-snippets
    :ensure t))

;;; LLM

(leaf copilot
  :ensure t
  :defun copilot--shutdown-server
  :init
  (defun turn-on-copilot-mode ()
    (interactive)
    (copilot-mode 1))
  (defun remove-copilot-shutdown-from-kill-emacs (&rest _)
    "`copilot--start-server'は、
サーバ起動のたびに`copilot--shutdown-server'を`kill-emacs-hook'へ登録します。
`copilot--shutdown-server'はnode言語サーバへJSON-RPCの`shutdown'を送って応答を待ちます。
しかしsystemdによるデーモンモードを使っていて、
`KillMode=control-group'で子プロセスもemacs本体と同時にSIGTERMされる状況では、
既に終了したnode言語サーバから応答が返ってこないため応答待ちで固まります。
結果としてサービス停止がsystemdの`TimeoutStopSec'(既定で約90秒)まで、
システムのシャットダウン全体が遅延します。
emacsサービス終了時に子プロセスはsystemdによりどのみち回収されるため、
デーモン使用時は`kill-emacs-hook'から起動直後に`copilot--shutdown-server'を除去して、
終了をブロックしないようにします。
https://github.com/copilot-emacs/copilot.el/issues/469"
    (when (daemonp)
      (remove-hook 'kill-emacs-hook #'copilot--shutdown-server)))
  ;; 起動時に無限再帰してしまう問題から`global-copilot-mode'をしばらく諦める。
  ;; issueはcloseしていますが問題は継続していることを確認しています。
  ;; <https://github.com/copilot-emacs/copilot.el/issues/226>
  :hook ((conf-mode-hook prog-mode-hook text-mode-hook) . turn-on-copilot-mode)
  :advice (:after copilot--start-server remove-copilot-shutdown-from-kill-emacs)
  :bind
  ("C-; C-k" . copilot-mode)
  (:copilot-completion-map
   ("<tab>" . copilot-accept-completion)
   ("TAB" . copilot-accept-completion)
   ("C-M-n" . copilot-next-completion)
   ("C-M-t" . copilot-previous-completion)))

(leaf gh-copilot-chat
  :doc
  "`copilot-chat'から`gh-copilot-chat'に改名された。
  MELPAではまだ旧名の改名前のバージョンしか配布されていないため`:vc'で直接取得する。
  MELPAで`gh-copilot-chat'が配布されたら`:ensure t'に戻す。"
  :vc (:url "https://github.com/chep/gh-copilot-chat.el")
  :require t ; `:vc'でインストールする場合は自動ロードがうまくいかないので必要。
  :custom
  (gh-copilot-chat-default-model . "gpt-6.1-sol")
  (gh-copilot-chat-commit-model . "claude-opus-5.5")
  (gh-copilot-chat-frontend . 'shell-maker)
  (gh-copilot-chat-markdown-prompt . "日本語で答えてください。")
  :bind
  ("C-; C-;" . gh-copilot-chat-display)
  ("C-; C-a" . gh-copilot-chat-ask-and-insert)
  ("C-; C-b" . gh-copilot-chat-list)
  ("C-; C-c" . gh-copilot-chat-regenerate-commit-message)
  ("C-; C-d" . gh-copilot-chat-doc)
  ("C-; C-e" . gh-copilot-chat-explain)
  ("C-; C-f" . gh-copilot-chat-fix)
  ("C-; C-l" . gh-copilot-chat-add-current-buffer)
  ("C-; C-m" . gh-copilot-chat-set-model)
  ("C-; C-o" . gh-copilot-chat-optimize)
  ("C-; C-q" . gh-copilot-chat-reset)
  ("C-; C-r" . gh-copilot-chat-review)
  ("C-; C-t" . gh-copilot-chat-test)
  ("C-; C-u" . gh-copilot-chat-del-current-buffer)
  ;; Gitコミットメッセージの編集開始時にGitHub Copilotによるコミットメッセージを挿入する。
  :hook (git-commit-setup-hook . gh-copilot-chat-insert-commit-message-no-clobber))

;;; テキスト処理

(leaf mule-cmds
  :doc "Windowsなどでも優先してUTF-8を使う。"
  :config
  (set-default-coding-systems 'utf-8-unix)
  (prefer-coding-system 'utf-8))

(leaf undo-tree
  :ensure t
  :global-minor-mode global-undo-tree-mode
  :blackout t
  :custom
  (undo-tree-enable-undo-in-region . nil)
  (undo-tree-history-directory-alist . `(("" . ,(concat user-emacs-directory "undo-tree/"))))
  (undo-tree-visualizer-timestamps . t)
  :defvar undo-tree-visualizer-mode-map
  :config
  (dvorak-set-key-prog undo-tree-visualizer-mode-map)
  (define-key undo-tree-visualizer-mode-map (kbd "C-g") 'undo-tree-visualizer-quit))

(leaf expand-region
  :ensure t)
(leaf multiple-cursors
  :ensure t)
(leaf point-undo
  :vc (:url "https://github.com/ncaq/point-undo")
  :require t)
(leaf symbolword-mode
  :ensure t
  :require t
  :global-minor-mode t
  :blackout t)

(leaf smartparens
  :ensure t
  :require smartparens-config
  :global-minor-mode
  smartparens-global-mode
  show-smartparens-global-mode
  :blackout t
  :custom (sp-escape-quotes-after-insert . nil)
  :bind
  (:smartparens-mode-map
   ("C-(" . sp-backward-slurp-sexp)
   ("C-)" . sp-slurp-hybrid-sexp)
   ("M-(" . sp-backward-barf-sexp)
   ("M-)" . sp-forward-barf-sexp)
   ("M-k" . sp-splice-sexp)
   ("C-M-k" . sp-raise-sexp)
   ("C-M-u" . sp-split-sexp)
   ([remap backward-kill-sexp] . sp-backward-kill-sexp)
   ([remap backward-list] . sp-backward-symbol)
   ([remap backward-sexp] . sp-backward-sexp)
   ([remap beginning-of-defun] . sp-backward-down-sexp)
   ([remap end-of-defun] . sp-down-sexp)
   ([remap forward-list] . sp-forward-symbol)
   ([remap forward-sexp] . sp-forward-sexp)
   ([remap kill-sexp] . sp-kill-sexp)
   ([remap mark-sexp] . sp-mark-sexp))
  :defun
  sp-local-pair
  sp-pair
  :config
  (sp-pair "｢" "｣" :actions '(insert wrap autoskip navigate))
  (sp-pair "「" "」" :actions '(insert wrap autoskip navigate))
  (sp-pair "『" "』" :actions '(insert wrap autoskip navigate))

  ;; based on https://github.com/Fuco1/smartparens/wiki/Permissions
  (defun my-create-newline-and-enter-sexp (&rest _ignored)
    "Open a new brace or bracket expression, with relevant newlines and indent. "
    (newline)
    (indent-according-to-mode)
    (forward-line -1)
    (indent-according-to-mode))
  (sp-pair "{" nil :post-handlers '((my-create-newline-and-enter-sexp "RET"))))

(leaf string-inflection
  :ensure t
  :config
  (defun string-inflection-dwim-style-cycle ()
    "メジャーモードに従ってありえる命名候補を自動的に変更します。
判断できなければ`string-inflection-all-cycle'に投げます。"
    (interactive)
    (pcase major-mode
      ;; snake_case => UPPER_SNAKE_CASE => PascalCase
      ((or 'c++-mode 'c-mode 'ruby-mode 'rust-mode 'rustic-mode 'tuareg-mode)
       (string-inflection-ruby-style-cycle))
      ;; snake_case => PascalCase
      ('elixir-mode (string-inflection-elixir-style-cycle))
      ;; snake_case => UPPER_SNAKE_CASE => PascalCase
      ('python-mode (string-inflection-python-style-cycle))
      ;; camelCase => UPPER_SNAKE_CASE => PascalCase
      ((or 'csharp-mode
           'd-mode
           'elm-mode
           'groovy-mode
           'haskell-ts-mode
           'java-mode
           'js-ts-mode
           'sbt-mode
           'scala-mode
           'tsx-ts-mode
           'typescript-ts-mode)
       (string-inflection-java-style-cycle))
      ;; 全ての変換を含みます。
      (_ (string-inflection-all-cycle)))))

(leaf editorconfig
  :ensure t
  :global-minor-mode t
  :blackout t)

(leaf whitespace
  :global-minor-mode global-whitespace-mode
  :blackout global-whitespace-mode
  :custom
  (whitespace-action . '(auto-cleanup))
  (whitespace-style . '(face tabs spaces trailing empty))
  :init
  (defun whitespace-cleanup-turn-off ()
    (interactive)
    (setq-local whitespace-action (remove 'auto-cleanup whitespace-action)))
  :config
  ;; modus-themes-with-colorsはevalベースのマクロのためバイトコンパイラが変数を追跡できない
  (with-no-warnings
    (modus-themes-with-colors
     (set-face-attribute 'whitespace-empty nil :foreground bg-red-nuanced)
     (set-face-attribute 'whitespace-space nil :background bg-dim)
     (set-face-attribute 'whitespace-tab nil :foreground bg-inactive)
     (set-face-attribute 'whitespace-trailing nil :foreground bg-red-nuanced))))

(leaf prettier-rc
  :ensure t
  :defun prettier-rc
  :preface
  (defun prettier-rc-override-other-format (orig-fun &rest args)
    "`prettier-rc-mode'が有効な時は`ORIG-FUN'の代わりに`prettier-rc'を呼び出します。
`prettier-rc'はアドバイスの引数は無視します。"
    (if (bound-and-true-p prettier-rc-mode)
        (prettier-rc)
      (apply orig-fun args)))
  ;; `prettier-rc-override-other-format'を`lsp-format-buffer'のアドバイスとして登録します。
  ;; prettierが対応している言語のフォーマッターがだいたいprettierより安定せず、
  ;; prettierに比べてコードを壊してしまうことが多いので、
  ;; 置き換えると有用です。
  ;; 関数定義レベルのアドバイスなので、
  ;; `.dir-locals.el'等で`lsp-format-buffer-on-save'を`t'に上書きされても勝てます。
  :advice (:around lsp-format-buffer prettier-rc-override-other-format)
  :init
  (defun prettier-toggle-setup ()
    "prettierの有効無効キーバインドを使えるようにして、自動prettier適応を有効にします。"
    (interactive)
    ;; 全体フォーマットをEmacsではなくprettierが行うようにします。
    (local-set-key [remap indent-whole-buffer] 'prettier-rc)
    ;; M-iでprettier-rcの一時的無効化が出来るようにします。
    (local-set-key (kbd "M-i") 'prettier-rc-mode)
    ;; `prettier-rc'を有効化。
    (prettier-rc-mode 1)))

;;; Crypt

(leaf sops
  :ensure t
  :global-minor-mode global-sops-mode)

;;; Git

(leaf magit
  :ensure t
  :require t
  :defun
  magit-git-string
  magit-primary-remote
  magit-run-git-async
  magit-start-process
  :init
  (eval-and-compile
    (defun magit-get-default-branch ()
      "リモートのデフォルトブランチを取得する。
大抵はmasterかmain。"
      (let ((remote (magit-primary-remote)))
        (magit-git-string "symbolic-ref" "--short" (format "refs/remotes/%s/HEAD" remote)))))
  (defun magit-find-file-to-default-branch ()
    "今いるファイルのデフォルトブランチのリビジョンを開く。"
    (interactive)
    (magit-find-file (magit-get-default-branch) (buffer-file-name)))
  (defun magit-find-file-to-head ()
    "今いるファイルのHEADのリビジョンを開く。"
    (interactive)
    (magit-find-file "HEAD" (buffer-file-name)))
  (defun magit-diff-range-to-default-branch ()
    "今いるファイルのデフォルトブランチとのdiffを閲覧する。"
    (interactive)
    (magit-diff-range (magit-get-default-branch) nil (list (buffer-file-name))))
  (defun magit-diff-range-to-head ()
    "今いるファイルのHEADとのdiffを閲覧する。"
    (interactive)
    (magit-diff-range "HEAD" nil (list (buffer-file-name))))
  (defun gh-pr-create-web ()
    "GitHub CLIを使ってPull Requestを作成する画面をwebで開く。
Forgeとかにも作成機能はあるが、レビュアーやラベルやProjectsの指定はwebの方が楽。"
    (interactive)
    (let ((process (magit-run-git-async "push" "--verbose" "--set-upstream" "origin")))
      (set-process-sentinel
       process
       (lambda (_process _event)
         (magit-start-process "gh" nil "pr" "create" "--assignee" "@me" "--fill" "--web")))))
  (defun gh-repo-view-web ()
    "GitHub CLIを使って現在フォーカスしているリポジトリをwebで開きます。"
    (interactive)
    (magit-start-process "gh" nil "repo" "view" "--web"))
  :bind
  ("M-g F" . magit-pull)
  ("M-g H" . magit-diff-range-to-head)
  ("M-g M" . magit-diff-range-to-default-branch)
  ("M-g a" . magit-snapshot-both)
  ("M-g b" . magit-blame)
  ("M-g d" . magit-diff)
  ("M-g f" . magit-find-file)
  ("M-g g" . magit-dispatch)
  ("M-g h" . magit-find-file-to-head)
  ("M-g l" . magit-log-buffer-file)
  ("M-g m" . magit-find-file-to-default-branch)
  ("M-g q" . gh-pr-create-web)
  ("M-g s" . magit-status)
  ("M-g v" . gh-repo-view-web)
  ("M-g w" . magit-branch-checkout)
  ("M-g z" . magit-stash-both)
  :config
  (leaf magit-mode
    :after t
    :defvar magit-mode-map
    :config (swap-set-key magit-mode-map '(("p" . "t") ("M-p" . "M-t"))))
  (leaf magit-diff
    :after t
    :custom (magit-diff-visit-prefer-worktree . t)
    ;; `magit-diff-visit-worktree-file'は`C-<return>'でも代用出来て、
    ;; 検索の誤爆の原因になるので無効化する。
    :bind (:magit-diff-section-map ("C-j" . nil)))
  (leaf magit-pull
    :custom (magit-pull-or-fetch . t))
  (leaf magit-wip
    :blackout t
    :custom (magit-wip-mode . t))
  (leaf magit-commit
    :after t
    :config
    ;; `magit-commit'はデフォルトで`--verbose'が有効。
    ;; commitlintがdiff部分を誤検出するため無効化する。
    (oset (get 'magit-commit 'transient--prefix) default-value nil))
  (leaf git-commit
    :custom (git-commit-major-mode . #'markdown-mode)
    :init
    (defun yas-insert-snippet-conventional-commits-type ()
      "@commitlint/config-conventionalが受け付けるtypeを選択して入力する。"
      (interactive)
      (yas-expand-snippet (yas-lookup-snippet "conventional-commits-type")))
    :bind (:git-commit-mode-map ("M-z" . yas-insert-snippet-conventional-commits-type))
    :config
    ;; コミットメッセージ編集画面での幅に基づく自動改行を無効化
    (remove-hook 'git-commit-setup-hook 'git-commit-setup-auto-fill)
    (modify-coding-system-alist 'file "COMMIT_EDITMSG" 'utf-8-unix)
    (swap-set-key git-commit-mode-map '(("p" . "t") ("M-p" . "M-t"))))
  (leaf git-rebase
    :after t
    :defvar git-rebase-mode-map
    :config (swap-set-key git-rebase-mode-map '(("p" . "t") ("M-p" . "M-t"))))
  (leaf git-modes
    :ensure t
    :mode ("/.dockerignore\\'" . gitignore-mode))
  (leaf forge
    :ensure t
    :require t
    :custom
    (forge-add-pullreq-refspec . nil) ; PR作る時にrefを自動生成しない。
    (forge-post-fill-region . nil) ; issueなどを自動改行しない。
    :defun forge-get-repository
    :init
    (defun forge-pull-when-forge-repo ()
      "forgeが設定されているリポジトリでは`forge-pull'を実行する。"
      (when (forge-get-repository :tracked?)
        (forge-pull)))
    :advice (:after magit-pull forge-pull-when-forge-repo)
    :config
    (leaf sqlite3
      :unless (and (fboundp 'sqlite-available-p) (sqlite-available-p))
      :doc "Emacsのbuilt-inのSQLite機能が使えない場合、フォールバックとして有効にします。"
      :ensure t
      :require t)))

(leaf git-gutter
  :ensure t
  :global-minor-mode global-git-gutter-mode
  :blackout t
  :hook (magit-post-refresh-hook . git-gutter:update-all-windows))

(leaf git-link
  :ensure t
  :custom
  (git-link-open-in-browser . t)
  (git-link-use-commit . t)
  :bind ("M-g p" . git-link))

(leaf pr-review
  :ensure t
  :bind (("M-g R" . pr-review) ("M-g r" . pr-review-notification))
  :config
  (leaf pr-review-listview
    :require t
    :after t
    :defvar pr-review-listview-mode-map
    :config (swap-set-key pr-review-listview-mode-map '(("p" . "t") ("C-c C-p" . "C-c C-t")))))

;;; Docker

(leaf docker
  :ensure t
  :init
  (defun docker-image-mode-setup ()
    "イメージ名の幅を広く取ります。"
    (setf (cadr (aref tabulated-list-format 0)) 100))
  :hook (docker-image-mode-hook . docker-image-mode-setup))

(leaf dockerfile-mode
  :ensure t)

;;; IME

(leaf *input-method
  :leaf-autoload nil
  :init
  (defun off-input-method ()
    (interactive)
    (deactivate-input-method))
  (defun on-input-method ()
    (interactive)
    (activate-input-method default-input-method))
  (defun cursor-color-toggle ()
    (if current-input-method
        (set-face-background 'cursor "#00629D")
      (set-face-background 'cursor "#839496")))
  (defun cursor-color-direct ()
    (set-face-background 'cursor "#839496"))
  :hook
  (input-method-activate-hook . cursor-color-toggle)
  (input-method-deactivate-hook . cursor-color-direct)
  (window-configuration-change-hook . cursor-color-toggle))

(leaf flyspell
  :after t
  :bind (:flyspell-mode-map ("C-," . nil) ("C-." . nil)))

(leaf mozc-im
  :ensure t
  :when (member system-type '(gnu gnu/linux gnu/kfreebsd))
  :require t
  :custom
  (default-input-method . "japanese-mozc-im")
  (mozc-candidate-style . 'echo-area)
  `(mozc-helper-program-name . ,(executable-find "mozc_emacs_helper")))

;;; 汎用プログラミング機能

(leaf lsp-mode
  :ensure t
  :after t
  :preface
  ;; s-lだと大概のディスプレイマネージャでロックされてしまうので変更。
  ;; lsp-modeの何かを読み込んだ時点でdefvarでkeymapが作成されてしまうため、
  ;; 先に初期化が必要。
  (defvar lsp-keymap-prefix "C-M-z")
  :custom
  (lsp-auto-execute-action . nil) ; アクションが1つだけでも実行するか確認する
  (lsp-auto-guess-root . t) ; 自動的にimportする
  (lsp-disabled-clients . '(copilot-ls)) ; 専用のcompanyベースのcopilot.elの方が高機能なため無効化
  (lsp-enable-snippet . nil) ; 補完からスニペット展開をするのを無効化
  (lsp-file-watch-threshold . 10000) ; 監視ファイル警告を緩める
  (lsp-imenu-sort-methods . '(position)) ; sortがデフォルトでは種類別になっている
  (lsp-warn-no-matched-clients . nil) ; クライアントが見つからない時の警告を無効化
  :defun
  lsp-code-actions-at-point
  lsp:code-action-title
  ;; `prog-mode'を継承したモード全体でlsp-modeを有効にしてしまう。
  ;; 見つからない時の警告は`lsp-warn-no-matched-clients'で無効化。
  :hook ((prog-mode-hook markdown-mode-hook) . lsp-deferred)
  :bind
  ((:lsp-mode-map
    ("C-S-SPC" . nil)
    ("C-c C-a" . lsp-execute-code-action)
    ("C-c C-i" . lsp-format-region)
    ("C-c C-r" . lsp-rename)
    ("C-c C-s" . lsp-lens-mode)
    ("C-c C-t" . lsp-describe-thing-at-point)
    ("C-c C-w" . lsp-workspace-restart)
    ([remap indent-whole-buffer] . lsp-format-buffer))
   (:lsp-signature-mode-map ("M-n" . nil) ("M-p" . nil)))
  :config
  (dvorak-set-key-prog lsp-signature-mode-map)
  (leaf lsp-ui
    :ensure t
    :custom
    (lsp-ui-doc-header . t) ; 何を見ているのかわからなくなりがちなので名前が含まれるヘッダも表示
    (lsp-ui-doc-include-signature . t) ; シグネチャも表示する
    (lsp-ui-doc-position . 'bottom) ; カーソル位置はコード、上はflycheckにかぶさるので下
    (lsp-ui-sideline-enable . nil) ; エラーはflycheckで出すので幅を取るサイドラインは不要
    :bind
    (:lsp-ui-mode-map
     ("C-c C-d" . lsp-ui-doc-show) ; 手動でドキュメントを表示するコマンド
     ([remap helm-imenu] . lsp-ui-imenu)
     ([remap smart-jump-go] . lsp-ui-peek-find-definitions)
     ([remap smart-jump-references] . lsp-ui-peek-find-references)
     ("C->" . lsp-ui-peek-find-implementation)
     ("C-c C-." . lsp-find-type-definition))
    :defvar lsp-ui-peek-mode-map
    :config (dvorak-set-key-prog lsp-ui-peek-mode-map))
  (leaf dap-mode
    :ensure t
    :hook
    (lsp-mode-hook . dap-mode)
    (lsp-mode-hook . dap-ui-mode)))

(leaf flycheck
  :ensure t
  :global-minor-mode global-flycheck-mode
  :blackout t
  :custom
  (flycheck-display-errors-function . nil) ; Echoエリアにエラーを表示しない。
  ;; HaskellはLSP(HLS)が診断を提供するためネイティブcheckerは冗長。
  ;; 有効なままだとバッファを開くたびにghc/hlint/stackの実行ファイル探索が走り、
  ;; `.hs'を開くのが異様に遅くなるため無効化する。
  (flycheck-disabled-checkers . '(haskell-ghc haskell-hlint haskell-stack-ghc))
  :bind
  (:flycheck-mode-map
   ("C-z" . flycheck-list-errors)
   ([remap previous-error] . flycheck-previous-error)
   ([remap next-error] . flycheck-next-error))
  :defvar
  flycheck-error-list-buffer
  flycheck-error-list-mode-map
  :config (dvorak-set-key flycheck-error-list-mode-map))

(leaf flymake
  :bind
  (:flymake-mode-map
   ("C-z" . flymake-show-buffer-diagnostics)
   ([remap previous-error] . flymake-goto-prev-error)
   ([remap next-error] . flymake-goto-next-error)))

(leaf language-detection
  :ensure t
  :init
  (defun language-detection-mode-switch ()
    "`(language-detection-buffer)'の結果に従ってモードを切り替えます。
典型的な使い方として、
PerlとPrologを自動識別するのは非常に有用です。"
    (interactive)
    (let ((mode
           (pcase (language-detection-buffer)
             ('ada 'ada-mode)
             ('awk 'awk-mode)
             ('c 'c-mode)
             ('cpp 'c++-mode)
             ('clojure 'clojure-mode)
             ('csharp 'csharp-mode)
             ('css 'css-mode)
             ('dart 'dart-mode)
             ('delphi 'delphi-mode)
             ('emacslisp 'emacs-lisp-mode)
             ('erlang 'erlang-mode)
             ('fortran 'fortran-mode)
             ('fsharp 'fsharp-ts-mode)
             ('go 'go-mode)
             ('groovy 'groovy-mode)
             ('haskell 'haskell-ts-mode)
             ('html 'web-mode)
             ('java 'java-mode)
             ('javascript 'js-ts-mode)
             ('json 'json-mode)
             ('latex 'latex-mode)
             ('lisp 'lisp-mode)
             ('lua 'lua-mode)
             ('matlab 'octave-mode)
             ('objc 'objc-mode)
             ('perl 'perl-mode)
             ('php 'php-mode)
             ('prolog 'sweeprolog-mode)
             ('python 'python-mode)
             ('r 'r-mode)
             ('ruby 'ruby-mode)
             ('rust 'rustic-mode)
             ('scala 'scala-mode)
             ('shell 'shell-script-mode)
             ('smalltalk 'smalltalk-mode)
             ('sql 'sql-mode)
             ('swift 'swift-mode)
             ('xml 'nxml-mode)
             (_ nil))))
      (if (not mode)
          (error "モードを推定できませんでした。")
        (if (not (fboundp mode))
            (error (concat "モードに対応する関数がインストールされていません: " mode))
          (funcall mode))))))

(leaf quickrun
  :ensure t)

;;; 各言語モード

;; 一行で収まる他と関連性の薄いもの

(leaf apache-mode
  :ensure t)
(leaf bicep-ts-mode
  :ensure t
  :mode "\\.bicep\\'")
(leaf bnf-mode
  :ensure t)
(leaf conf-mode
  :mode
  "/credentials\\'"
  "\\.dsk\\'")
(leaf csv-mode
  :ensure t)
(leaf dhall-mode
  :ensure t)
(leaf dotenv-mode
  :ensure t
  :mode "\\.env\\..*\\'")
(leaf egison-mode
  :ensure t
  :mode ("\\.egi\\'" . egison-mode))
(leaf generic-x
  :require t)
(leaf go-mode
  :ensure t)
(leaf graphql-mode
  :ensure t
  :hook (graphql-mode-hook . prettier-toggle-setup))
(leaf graphviz-dot-mode
  :ensure t
  :custom (graphviz-dot-auto-indent-on-semi . nil))
(leaf hcl-mode
  :ensure t
  :config (add-to-list 'safe-local-variable-values '(hcl-indent-level . 2)))
(leaf inf-lisp
  :custom (inferior-lisp-program . "sbcl --noinform"))
(leaf julia-mode
  :ensure t)
(leaf mediawiki
  :ensure t
  :mode "\\.wiki\\'")
(leaf nginx-mode
  :ensure t)
(leaf opascal-mode
  :mode
  "\\.dfm\\'"
  "\\.pas\\'")
(leaf plantuml-mode
  :ensure t
  :mode "\\.puml\\'"
  :custom (plantuml-default-exec-mode . 'executable))
(leaf powershell
  :ensure t)
(leaf protobuf-mode
  :ensure t)
(leaf robots-txt-mode
  :ensure t)
(leaf scheme
  :custom (scheme-program-name . "gosh"))
(leaf ssh-config-mode
  :ensure t
  :mode
  "\\.ssh/config\\'"
  "sshd?_config\\'")
(leaf systemd
  :ensure t)
(leaf terraform-mode
  :ensure t)
(leaf wat-ts-mode
  :ensure t
  :mode
  "\\.wat\\'"
  "\\.wast\\'")
(leaf yaml-mode
  :ensure t
  :mode "\\.yaml\\.lock\\'"
  :hook (yaml-mode-hook . prettier-toggle-setup))
(leaf yarn-mode
  :ensure t)

;;; C/C++

(leaf cc-mode
  :after t
  :defvar c-mode-base-map
  :config (dvorak-set-key-prog c-mode-base-map))

;;; CSS

(leaf css-mode
  :custom (css-indent-offset . 2)
  :hook ((css-mode-hook scss-mode-hook) . prettier-toggle-setup))

(leaf less-css-mode
  :hook (less-css-mode-hook . prettier-toggle-setup))

;;; D

(leaf d-mode
  :ensure t
  :after cc-vars
  :defvar c-default-style
  :config
  (add-to-list 'c-default-style '(d-mode . "java"))
  (leaf dfmt
    :ensure t
    :bind
    (:d-mode-map
     ([remap indent-whole-buffer] . dfmt-buffer) ([remap save-buffer] . dfmt-save-buffer)))
  (leaf company-dcd
    :ensure t
    :hook (d-mode-hook . company-dcd-mode)
    :bind
    (:company-dcd-mode-map
     ("C-c ," . nil)
     ("C-c ." . nil)
     ("C-c ?" . nil)
     ("C-c s" . nil)
     ("C-c C-d" . company-dcd-show-ddoc-with-buffer)
     ("M-." . company-dcd-goto-definition))))

;;; ebuild

(leaf ebuild-mode
  :init
  (defun ebuild-mode-setup ()
    (setq-local sh-basic-offset 4)) ; ebuildのインデントは伝統的に4
  :hook (ebuild-mode-hook . ebuild-mode-setup))

;;; Emacs Lisp

(leaf elisp-mode
  :custom (flycheck-emacs-lisp-load-path . 'inherit)
  :bind (:emacs-lisp-mode-map ("C-M-q" . nil)))

(leaf elisp-autofmt
  :ensure t
  :init
  (eval-and-compile
    (defun in-user-emacs-directory-not-user-config-p ()
      "In `.emacs.d', not (`early-init.el' or `init.el').
`elpa'配下のパッケージなど、自分で書いた設定ではないファイルを判別します。"
      (let ((file-path (buffer-file-name)))
        (and file-path
             (file-in-directory-p file-path user-emacs-directory)
             (not
              (seq-some
               (lambda (name)
                 (file-equal-p file-path (expand-file-name name user-emacs-directory)))
               '("early-init.el" "init.el"))))))
    (defun elisp-autofmt-check-elisp-autofmt-exists-and-not-package ()
      "`.elisp-autofmt'があり、`.emacs.d'にインストールされたパッケージではない時に保存時の整形を行います。
`elpa'配下で整形するとautoloadsの生成と衝突します。"
      (and (elisp-autofmt-check-elisp-autofmt-exists)
           (not (in-user-emacs-directory-not-user-config-p))))
    (defun elisp-autofmt-setup ()
      (add-hook 'emacs-lisp-mode-hook 'elisp-autofmt-mode)))
  :custom (elisp-autofmt-on-save-p . 'elisp-autofmt-check-elisp-autofmt-exists-and-not-package)
  :hook (after-init-hook . elisp-autofmt-setup)
  :bind (:emacs-lisp-mode-map ([remap indent-whole-buffer] . elisp-autofmt-buffer)))

(leaf flycheck-package
  :ensure t
  :defun flycheck-package-setup
  :config (flycheck-package-setup))

(leaf helpful
  :ensure t
  :bind
  ([remap describe-function] . helpful-callable)
  ([remap describe-key] . helpful-key)
  ([remap describe-symbol] . helpful-symbol)
  ([remap describe-variable] . helpful-variable)
  :advice (:after helpful-at-point other-window-backward)
  :defvar helpful-mode-map
  :config (dvorak-set-key-prog helpful-mode-map))

(leaf eldoc
  :blackout t
  :hook
  emacs-lisp-mode-hook
  ielm-mode-hook)

(leaf elisp-slime-nav
  :ensure t
  :bind (:elisp-slime-nav-mode-map ("C-c C-d" . helpful-at-point))
  :hook
  emacs-lisp-mode-hook
  help-mode-hook)

(leaf macrostep
  :ensure t)

(leaf profiler
  :after t
  :defvar profiler-report-mode-map
  :config (dvorak-set-key-prog profiler-report-mode-map))

(leaf ielm
  :bind (:ielm-map ("C-c C-d" . helpful-at-point)))

;;; Elm

(leaf elm-mode
  :ensure t
  :bind (:elm-mode-map ("C-c C-f" . nil)))

;;; F#

(leaf fsharp-ts-mode
  :ensure t
  :custom (fsharp-ts-guess-indent-offset . t)
  :hook
  (fsharp-ts-mode-hook . fsharp-ts-dotnet-mode)
  (fsharp-ts-mode-hook . fsharp-ts-repl-minor-mode)
  :config
  (leaf lsp-fsharp
    :custom
    (lsp-fsharp-use-dotnet-tool-for-fsac . nil))) ; nixで宣言的にインストールされていることが前提

;;; Haskell

(leaf haskell-ts-mode
  :doc
  "比較的高速なのでsyntaxハイライトなどはhaskell-ts-modeを使います。
便利機能は使いたいのでhaskell-modeも残します。"
  :ensure t
  :mode ("\\.hs\\'" . haskell-ts-mode)
  :bind
  (:haskell-ts-mode-map
   ("C-c C-b" . haskell-hoogle)
   ("C-c C-c" . haskell-session-change-target)
   ("C-c C-l" . haskell-process-load-file)
   ("C-c C-o" . lsp-haskell-execute-code-action-add-signature)
   ("C-c C-p" . haskell-command-insert-language-pragma)
   ("C-c C-r" . haskell-process-reload)
   ("C-c C-t" . haskell-process-do-type)
   ("C-c C-v" . haskell-cabal-visit-file)
   ("C-c C-z" . haskell-interactive-switch)))

(leaf haskell-mode
  :ensure t
  :after haskell-ts-mode
  :config
  ;; 影響はないが、周辺ツールによって変更されるのを手動で認証しなくて済むようにする。
  (add-to-list 'safe-local-variable-values '(haskell-indent-spaces . 4))
  (add-to-list 'safe-local-variable-values '(haskell-indentation-layout-offset . 2))
  (add-to-list 'safe-local-variable-values '(haskell-indentation-left-offset . 2))
  (add-to-list 'safe-local-variable-values '(haskell-indentation-starter-offset . 2))
  (add-to-list 'safe-local-variable-values '(haskell-indentation-where-post-offset . 2))
  (add-to-list 'safe-local-variable-values '(haskell-indentation-where-pre-offset . 2))
  (add-to-list 'safe-local-variable-values '(haskell-process-use-ghci . t))
  (leaf haskell-commands
    :doc
    "`haskell-command-insert-language-pragma'のため必要。
`:commands'ではうまくいかない。"
    :require t)
  (leaf haskell-hoogle
    :custom
    (haskell-hoogle-command . nil)
    (haskell-hoogle-url . "https://www.stackage.org/lts/hoogle?q=%s"))
  (leaf haskell-interactive-mode
    :after t
    :defvar haskell-interactive-mode-map
    :config (dvorak-set-key-prog haskell-interactive-mode-map)))

(leaf lsp-haskell
  :ensure t
  :custom
  ;; フォーマッターをfourmoluにします。
  (lsp-haskell-formatting-provider . "fourmolu")
  ;; 関数補完からの自動importはcompanyから誤爆する可能性が高すぎるので無効化します。
  (lsp-haskell-plugin-ghcide-completions-config-auto-extend-on . nil)
  ;; lintが厳しいだけならともかく、StrictDataなどを有効化していても認識してくれないため無効化します。
  (lsp-haskell-plugin-stan-global-on . nil)
  :init
  (defun lsp-haskell-execute-code-action-add-signature ()
    "Execute code action of add signature.
Add the type signature that GHC infers to the function located below the point."
    (interactive)
    (let ((action
           (seq-find
            (lambda (e) (string-prefix-p "add signature" (lsp:code-action-title e)))
            (lsp-code-actions-at-point))))
      (if action
          (lsp-execute-code-action action)
        (message "I can't find add signature action for this point")))))

(leaf haskell-cabal
  :after t
  :defun haskell-mode-buffer-apply-command
  :defvar haskell-cabal-mode-map
  :init
  (defun cabal-fmt ()
    (interactive)
    (unless (fboundp 'haskell-mode-buffer-apply-command)
      (require 'haskell-commands))
    (haskell-mode-buffer-apply-command "cabal-fmt"))
  (defun cabal-gild ()
    (interactive)
    (unless (fboundp 'haskell-mode-buffer-apply-command)
      (require 'haskell-commands))
    (haskell-mode-buffer-apply-command "cabal-gild"))
  :config (dvorak-set-key-prog haskell-cabal-mode-map))

(leaf shakespeare-mode
  :ensure t)

;;; Java

(leaf java-mode
  :config
  (leaf lsp-java
    :ensure t
    :require t))

(leaf groovy-mode
  :ensure t)

;;; JavaScript/TypeScript

(leaf typescript-ts-mode
  :doc "Tree-SitterベースのTypeScriptモードを利用します。"
  :mode
  ;; 標準のTypeScriptファイル。
  ("\\.[cm]?ts\\'" . typescript-ts-mode)
  ;; ReactなどのJSXを含むTypeScript/JavaScriptファイル。
  ;; 現実的には`.ctsx'などはあまりないと思いますが一応マッピングします。
  ;; Major mode for editing TSX and JSX documents.
  ;; と説明に書いてあるのでtsxもjsxもカバーされます。
  ("\\.[cm]?[tj]sx\\'" . tsx-ts-mode)
  :hook
  ;; `lsp-javascript.el'が利用するフォーマッタはあまり強くないのでprettierを使います。
  (typescript-ts-base-mode-hook . prettier-toggle-setup)
  :bind (:typescript-ts-base-mode-map ("C-c C-f" . lsp-eslint-apply-all-fixes)))

(leaf js
  :doc "Tree-SitterベースのJavaScriptモードを利用します。"
  :mode ("\\.[cm]?js\\'" . js-ts-mode)
  :custom (js-indent-level . 2)
  :hook (js-base-mode-hook . prettier-toggle-setup)
  :bind (:js-base-mode-map ("C-c C-f" . lsp-eslint-apply-all-fixes)))

(leaf lsp-javascript
  :after t
  :custom
  ;; このlspのフォーマットはコードを壊しやすいので無効化します。
  ;; prettierに任せます。
  (lsp-javascript-format-enable . nil)
  ;; 同じパッケージで提供されているTypeScript向けも同様です。
  (lsp-typescript-format-enable . nil))

(leaf lsp-eslint
  :after t
  ;; `lsp-eslint-server-command'のデフォルト値はシステムのものを絶対呼び出せないので、
  ;; PATHにありそうなものを指定しておきます。
  ;; 実行バイナリのパス解決はNixに任せます。
  :custom (lsp-eslint-server-command . '("vscode-eslint-language-server" "--stdio")))

(leaf json-mode
  :doc
  "`json-ts-mode'はjsoncファイルはサポートしないので、
面倒なので通常の`json-mode'でまとめて扱います。"
  :ensure t
  :mode
  ("/\\(?:tsconfig\\|jsconfig\\).*\\.json\\'" . jsonc-mode) ; tscの設定はJSONC。
  ("/\\.vscode/.*\\.json\\'" . jsonc-mode) ; vscodeの設定はJSONC。
  ("/devcontainer\\.json\\'" . jsonc-mode) ; devcontainerの設定はJSONC。
  ("/flake\\.lock\\'" . json-mode) ; flakeのロックファイルはJSON。
  ("\\.code-snippets\\'" . jsonc-mode) ; VSCodeのスニペットはJSONC。
  ("\\.jsonc\\'" . jsonc-mode) ; JSONC拡張子に明示的にjsoncを割り当てます。
  :config
  (leaf lsp-mode
    :after t
    :defvar lsp-language-id-configuration
    :config
    ;; lsp-modeにjsoncの場合の言語idを認識させます。
    ;; JSON拡張子が優先されないように拡張子ベースのマッチを削除します。
    ;; JSONマッチに使われるのはjson-modeがマッチすれば十分なはずです。
    (setq lsp-language-id-configuration
          (cl-remove-if
           (lambda (entry)
             (and (stringp (car entry)) (string-equal (car entry) "\\.json$")))
           lsp-language-id-configuration))))

;;; Markdown

(leaf markdown-mode
  :ensure t
  :mode ("README\\.md\\'" . gfm-mode)
  :custom
  (markdown-fontify-code-blocks-natively . t) ; コードブロックにシンタックスハイライトをつける。
  :init
  (defun markdown-prettier-toggle-setup ()
    "`markdown-mode'で`git-commit-mode'ではないなら`prettier-toggle-setup'を実行します。
`git-commit-mode'を弾くのは`COMMIT_EDITMSG'がMarkdownであるとprettierが知らず、
そのファイル名で実行するとprettierがエラーを吐き出すからです。
正しく設定でprettierに教えるのも設定ファイルのコンフリクトで難しいです。
コミットメッセージをMarkdownとしてフォーマットする必要はそこまでないので、
単純に無効にしてしまいます。"
    (unless (bound-and-true-p git-commit-mode)
      (prettier-toggle-setup)))
  :hook (markdown-mode-hook . markdown-prettier-toggle-setup)
  :bind (:markdown-mode-map ("C-c k" . markdown-insert-kbd))
  :defvar
  markdown-mode-map
  markdown-code-lang-modes
  :config
  (dvorak-set-key-prog markdown-mode-map)
  (mapc
   (lambda (mode) (add-to-list 'markdown-code-lang-modes mode))
   '(("hs" . haskell-ts-mode)
     ("html" . web-mode)
     ("ini" . conf-mode)
     ("js" . js-ts-mode)
     ("jsx" . tsx-ts-mode)
     ("ps1" . powershell-mode)
     ("py" . python-mode)
     ("rb" . ruby-mode)
     ("rs" . rustic-mode)
     ("sqlite3" . sql-mode)
     ("ts" . typescript-ts-mode)
     ("tsx" . tsx-ts-mode)
     ("zsh" . sh-mode))))

;;; Nix

(leaf nix-mode
  :ensure t
  :config
  (leaf lsp-nix
    :after t
    :preface
    (defconst nixd-deployed-nixos-options-expr
      (format "(builtins.getFlake %S).nixosConfigurations.%S.options"
              (file-truename "/etc/nixos-flake")
              (system-name))
      "nixdに渡す、このホストにデプロイされているNixOSのオプションを取得する式。")
    (defconst nixd-deployed-home-manager-options-expr
      (concat nixd-deployed-nixos-options-expr ".home-manager.users.type.getSubOptions []")
      "nixdに渡す、home-managerのオプションを取得する式。")
    :custom
    (lsp-nix-nixd-formatting-command . ["nixfmt"])
    (lsp-nix-nixd-nixpkgs-expr . "import <nixpkgs> { }")
    (lsp-nix-nixd-nixos-options-expr . nixd-deployed-nixos-options-expr)
    (lsp-nix-nixd-home-manager-options-expr . nixd-deployed-home-manager-options-expr)
    :defvar lsp-clients ; lsp-modeによる定義。lsp-nixが読み込まれているときには読み込まれている。
    :config (setf (lsp--client-priority (gethash 'nixd-lsp lsp-clients)) 1)))

;;; OCaml

(leaf tuareg
  :ensure t
  :mode ("\\.ml[iylp]?\\'" . tuareg-mode)
  :config
  (leaf merlin
    :ensure t
    :hook (tuareg-mode-hook . merlin-mode)
    :config
    (leaf merlin-company
      :ensure t
      :require t)
    (leaf merlin-eldoc
      :ensure t
      :hook (merlin-mode-hook . merlin-eldoc-setup)))
  (leaf ocamlformat
    :ensure t
    :init
    (defun ocamlformat-setup ()
      (add-hook 'before-save-hook 'ocamlformat-before-save nil t))
    :hook (tuareg-mode-hook . ocamlformat-setup))
  (leaf utop
    :ensure t
    :hook (tuareg-mode-hook . utop-minor-mode)))

(leaf dune
  :ensure t
  :config
  (leaf dune-format
    :ensure t
    :hook (dune-mode-hook . dune-format-on-save-mode)))

;;; Prolog

(leaf prolog
  :custom (prolog-system . 'swi))

(leaf sweeprolog
  :doc
  "sweepを使う場合、SWI-Prologは手動でビルドする必要があります。
[SWI-Prolog -- Installation on Linux, *BSD (Unix)](https://www.swi-prolog.org/build/unix.html)"
  :ensure t
  :mode (("\\.plt?\\'" "\\.pro\\'" "\\.P\\'" "\\.prolog\\'") . language-detection-mode-switch)
  :defun sweeprolog-identifier-at-point
  :init
  (defun sweeprolog-describe-predicate-at-point ()
    "
現在のポイントにあるPrologの述語を説明します。

ポイント位置にPrologの識別子がある場合、その識別子に関連する述語の説明を表示します。
識別子が存在しない場合はエラーメッセージ「There is no term at point.」を表示します。

この関数は主に`sweeprolog-identifier-at-point`と、
`sweeprolog-describe-predicate`と連携して動作します。
`sweeprolog-identifier-at-point`は現在のポイントでの識別子を取得し、
`sweeprolog-describe-predicate`は識別子の述語を説明します。
"
    (interactive)
    (if-let ((symbol (sweeprolog-identifier-at-point)))
        (sweeprolog-describe-predicate symbol)
      (user-error "There is no term at point.")))
  (defun sweeprolog-setup ()
    ;; sweeprologがflymakeにしか対応していないためflycheckを無効化してflymakeを有効化します。
    (flycheck-mode -1)
    (flymake-mode 1))
  :hook (sweeprolog-mode-hook . sweeprolog-setup)
  :bind
  (:sweeprolog-mode-map
   ("C-M-m" . nil)
   ("C-c C-d" . sweeprolog-describe-predicate-at-point)
   ("C-c C-o" . sweeprolog-document-predicate-at-point)
   ("C-c C-w" . sweeprolog-restart)
   ("C-c C-z" . sweeprolog-top-level)
   ("C-c RET" . sweeprolog-insert-term-dwim)
   ("C-x d" . sweeprolog-mark-predicate)
   ("M-h" . nil)
   ("M-n" . nil)
   ("M-p" . nil)))

;;; Python

(leaf python
  :custom
  (python-indent-guess-indent-offset-verbose . nil)
  (python-shell-prompt-detect-failure-warning . nil)
  :defvar
  python-shell-completion-native-disabled-interpreters
  python-shell-virtualenv-root
  :config
  (leaf poetry
    :ensure t
    :commands poetry-track-virtualenv)
  (leaf pipenv
    :ensure t
    :commands pyvenv-track-virtualenv
    :defun
    pipenv--force-wait
    pipenv-projectile-after-switch-extended
    pipenv-venv
    :custom (pipenv-projectile-after-switch-function . #'pipenv-projectile-after-switch-extended)
    :config (add-to-list 'python-shell-completion-native-disabled-interpreters "pipenv"))
  (leaf lsp-pyright
    :ensure t
    :require t
    :init
    (defun lsp-pyright-setup ()
      "文脈に応じたPython環境のセットアップを行います。
poetryなどの自動的なトラッキングを使わずにマニュアルで有効にしてからlanguage serverを起動します。
そうしないとlsp-pyright-venv-pathに入る値が空になってしまうことがあるためです。
"
      (cond
       ;; poetry環境
       ((locate-dominating-file default-directory "pyproject.toml")
        (poetry-track-virtualenv)
        (setq-local lsp-pyright-venv-path python-shell-virtualenv-root)
        (lsp-deferred))
       ;; Pipenv環境
       ((locate-dominating-file default-directory "Pipfile")
        (pyvenv-track-virtualenv)
        (pipenv--force-wait (pipenv-venv))
        (when python-shell-virtualenv-root
          (setq-local pyvenv-activate (directory-file-name python-shell-virtualenv-root))
          (setq-local python-shell-interpreter "pipenv")
          (setq-local python-shell-interpreter-args "run python3")
          (setq-local lsp-pyright-venv-path python-shell-virtualenv-root))
        (lsp-deferred))
       (t
        (pyvenv-track-virtualenv)
        (when python-shell-virtualenv-root
          (setq-local pyvenv-activate (directory-file-name python-shell-virtualenv-root))
          (setq-local lsp-pyright-venv-path python-shell-virtualenv-root))
        (lsp-deferred))))
    :hook (python-mode-hook . lsp-pyright-setup)))

(leaf ein
  :ensure t)

;;; Raku

(leaf raku-mode
  :ensure t
  :custom (raku-indent-offset . 2)
  :config
  (leaf flycheck-raku
    :ensure t))

;;; Ruby

(leaf ruby-mode
  :after t
  :custom (ruby-insert-encoding-magic-comment . nil)
  :defvar ruby-mode-map
  :config
  (dvorak-set-key-prog ruby-mode-map)
  (leaf inf-ruby
    :ensure t
    :hook (ruby-mode-hook . inf-ruby-minor-mode)))

;;; Rust

(leaf rustic
  :ensure t
  :mode "\\.rs\\'"
  :custom
  (lsp-rust-analyzer-cargo-watch-command . "clippy")
  (rustic-format-display-method . 'ignore) ; Rustfmtのメッセージをポップアップしない
  (rustic-format-trigger . 'on-save)
  :config
  (add-to-list 'safe-local-variable-values '(rustic-indent-offset . 4))
  (put 'lsp-rust-analyzer-linked-projects 'safe-local-variable #'vectorp))

;;; Scala

(leaf scala-mode
  :ensure t
  :config
  (leaf lsp-metals
    :ensure t
    :require t)
  (leaf smartparens
    :config (sp-local-pair 'scala-mode "{" nil :post-handlers nil)))

(leaf sbt-mode
  :ensure t
  :commands
  sbt-start
  sbt-command
  :bind (:sbt:mode-map ("M-t" . comint-previous-input)))

;;; Sh Shell

(leaf sh-script
  :custom (sh-basic-offset . 2))

;;; Swift

(leaf swift-mode
  :ensure t
  :config
  (leaf lsp-sourcekit
    :ensure t
    :require t
    :when (eq system-type 'darwin)
    :custom
    `(lsp-sourcekit-executable
      .
      ,(concat
        "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/"
        "usr/bin/sourcekit-lsp")))
  (leaf swift-helpful
    :ensure t
    :when (eq system-type 'darwin)
    :bind (:swift-mode-map ([remap lsp-describe-thing-at-point] . swift-helpful)))
  (leaf company-sourcekit
    :ensure t
    :when (eq system-type 'darwin)
    :config (add-to-list 'company-backends 'company-sourcekit)))

;;; Web

(leaf web-mode
  :ensure t
  :mode
  "\\.[agj]sp\\'"
  "\\.as[cp]x\\'"
  "\\.djhtml\\'"
  "\\.ejs\\'"
  "\\.erb\\'"
  "\\.html?\\'"
  "\\.mustache\\'"
  "\\.php\\'"
  "\\.phtml\\'"
  "\\.tpl\\'"
  "\\.vue\\'"
  :hook (web-mode-hook . prettier-toggle-setup)
  :bind
  (:web-mode-map
   ;; 汎用コマンドを専用のものに置き換えます。
   ([remap comment-indent-new-line] . web-mode-comment-indent-new-line))
  :config
  ;; editorconfigなどが設定する値をsafeにする。
  (add-to-list 'safe-local-variable-values '(web-mode-block-padding . 2))
  (add-to-list 'safe-local-variable-values '(web-mode-indent-style . 2))
  (add-to-list 'safe-local-variable-values '(web-mode-script-padding . 2))
  (add-to-list 'safe-local-variable-values '(web-mode-style-padding . 2))
  (leaf smartparens
    :config (sp-local-pair 'web-mode "<" ">" :actions nil))
  (leaf lsp-html
    :after t
    :custom
    ;; このlspのフォーマットはコードを壊しやすいので無効化します。
    ;; prettierに任せます。
    (lsp-html-format-enable . nil)))

;;; XML

(leaf nxml-mode
  :mode "\\.fxml\\'"
  :custom (nxml-slash-auto-complete-flag . t)
  :defvar nxml-mode-map
  :bind (:nxml-mode-map ("M-h" . nil) ("C-M-t" . nil) ("C-M-p" . nxml-backward-element))
  :config
  (dvorak-set-key-prog nxml-mode-map)
  (leaf smartparens
    :config (sp-local-pair 'nxml-mode "<" ">" :actions nil)))

;; 起動終わりの処理

(leaf gcmh
  :doc "アイドル状態かなどの判定からGCを調整してくれます。"
  :ensure t
  :blackout t
  :custom (gcmh-mode . t))

;; Local Variables:
;; flycheck-disabled-checkers: (emacs-lisp-checkdoc)
;; End:
