# tmux, declared through the NixOS module: the plugins come from nixpkgs and
# are updated with the flake lock, so there is no plugin manager and nothing is
# downloaded at runtime. The result is /etc/tmux.conf; no per-user tmux.conf.
{ pkgs, ... }:

{
  programs.tmux = {
    enable = true;
    baseIndex = 1;
    keyMode = "vi";
    shortcut = "a";
    escapeTime = 0;
    terminal = "tmux-256color";
    clock24 = true;

    # The socket stays where tmux puts it by default. The module's "secure"
    # socket lives under $XDG_RUNTIME_DIR instead, and moving there hides every
    # session of a server that was started before the switch.
    secureSocket = false;

    plugins = with pkgs.tmuxPlugins; [
      yank
      vim-tmux-navigator
      resurrect
      # Last: tmux-cpu rewrites the #{cpu_*} placeholders of the status bar
      # composed below.
      cpu
    ];

    # Everything the plugins read while they load, then catppuccin, which must
    # run before the status bar is composed from the modules it defines.
    extraConfigBeforePlugins = /* tmux */ ''
      set -g mouse on
      set -ag terminal-overrides ",xterm-256color:RGB"

      # A double press of the prefix sends it to the application (the module
      # binds the second C-a to last-window instead).
      bind C-a send-prefix
      bind -n M-H previous-window
      bind -n M-L next-window

      set-option -g renumber-windows on
      set-option -g focus-events on

      # Copy mode
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
      bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

      # Window splitting and the session tree
      unbind %
      unbind '"'
      bind s split-window -v -c "#{pane_current_path}"
      bind v split-window -h -c "#{pane_current_path}"
      bind-key 'w' choose-tree -Zs

      set -g default-command "''${SHELL}"

      # tmux-resurrect: restore nvim sessions, save with prefix + S, restore
      # with prefix + L.
      set -g @resurrect-strategy-nvim 'session'
      set -g @resurrect-capture-pane-contents 'on'
      set -g @resurrect-save 'S'
      set -g @resurrect-restore 'L'

      # catppuccin
      set -g @catppuccin_flavor 'frappe'
      set -g @catppuccin_window_status_style "rounded"
      set -g @catppuccin_window_text "#W"
      set -g @catppuccin_window_current_text "#W"
      run-shell ${pkgs.tmuxPlugins.catppuccin.rtp}

      # Status bar, composed once catppuccin has defined its modules.
      set -g status-right-length 100
      set -g status-left-length 100
      set -g status-left ""
      set -g status-right "#{E:@catppuccin_status_application}"
      set -agF status-right "#{E:@catppuccin_status_cpu}"
      set -ag status-right "#{E:@catppuccin_status_session}"
      set -ag status-right "#{E:@catppuccin_status_uptime}"
      set-option -g status-position top
    '';
  };
}
