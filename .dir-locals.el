((nil . ((lsp-format-buffer-on-save . t)))
 ;; `leaf'をマクロとして整形させます。
 ;; `leaf-keywords'は存在しないパッケージへのautoloadを宣言していて定義の生成に失敗するので、指定しません。
 (emacs-lisp-mode . ((elisp-autofmt-load-packages-local . ("leaf")))))
