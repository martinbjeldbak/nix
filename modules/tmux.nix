# tmux, declared through the NixOS module: the plugins come from nixpkgs and
# are updated with the flake lock, so there is no plugin manager and nothing is
# downloaded at runtime. The result is /etc/tmux.conf; no per-user tmux.conf.
#
# Every colour comes from Noctalia (see home/noctalia/config.toml, user template
# "tmux"), which renders ~/.config/tmux/themes/noctalia.conf from the active
# palette and retints running servers when the mode flips. That is why there is
# no colour plugin here: this file owns the layout, the palette owns the colours.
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
      # Rewrites the #{cpu_*} placeholders of the status bar composed below.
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

      # ── Status bar ─────────────────────────────────────────────────────────
      # Colours are Noctalia's, not a tmux plugin's: the palette file sourced
      # at the end of this block defines @noctalia_* and every style option
      # from the active light/dark palette. Every style below is a format
      # string referencing those variables, so re-sourcing the file in a running
      # server (the template hook) repaints it without a restart. Only the
      # *content* is composed here. The caps of the window pills deliberately
      # use @noctalia_surface_container_low, i.e. the theme's status-style
      # background, so a pill blends into the bar.
      set-option -g status-position top
      set -g status-left ""
      set -g status-left-length 4
      # Marker the palette hook (~/.config/noctalia/hooks/tmux-reload.sh) looks
      # for, so it only retints servers that run this config.
      set -g @noctalia_managed 1
      set -g status-right-length 120
      set -g window-status-separator ""
      set -g window-status-format "#[fg=#{@noctalia_surface_container},bg=#{@noctalia_surface_container_low}]#[fg=#{@noctalia_on_surface_variant},bg=#{@noctalia_surface_container}] #I #W #[fg=#{@noctalia_surface_container},bg=#{@noctalia_surface_container_low}]"
      set -g window-status-current-format "#[fg=#{@noctalia_primary},bg=#{@noctalia_surface_container_low}]#[fg=#{@noctalia_on_primary},bg=#{@noctalia_primary},bold] #I #W #[fg=#{@noctalia_primary},bg=#{@noctalia_surface_container_low}]"
      # Right: what runs in the pane, CPU (tmux-cpu replaces #{cpu_percentage}
      # below with its script), the session name and the system uptime. The
      # session icon turns red while the prefix is held, which is the only
      # feedback that C-a is pending.
      set -g status-right "#[fg=#{@noctalia_primary}] #[fg=#{@noctalia_on_surface_variant}]#{pane_current_command} #[fg=#{@noctalia_outline_variant}]│#[fg=#{@noctalia_primary}] #[fg=#{@noctalia_on_surface_variant}]#{cpu_percentage} #[fg=#{@noctalia_outline_variant}]│#[fg=#{?client_prefix,#{@noctalia_error},#{@noctalia_primary}}] #[fg=#{@noctalia_on_surface_variant}]#S #[fg=#{@noctalia_outline_variant}]│#[fg=#{@noctalia_primary}]󰔟 #[fg=#{@noctalia_on_surface_variant}]#(ps -o etime= -p 1 | xargs) "

      # prefix + q: one second is too short to read three pane numbers
      set -g display-panes-time 2000

      # Last, so the variables above exist before the bar is drawn: the palette
      # styles. -q because the file only appears once Noctalia has rendered it
      # (first login), and the hook in ~/.config/noctalia/hooks/tmux-reload.sh
      # re-sources it in a running server on a light/dark flip.
      source-file -q ~/.config/tmux/themes/noctalia.conf
    '';
  };
}
