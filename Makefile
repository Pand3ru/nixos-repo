.PHONY: build update gc rs agenix dms-pull

HOST ?= thinkpad

rs:
	sudo nix-env --delete-generations +5
	echo Please run gc next

build:
	sudo nixos-rebuild switch --flake .#$(HOST)

update:
	nix flake update
	sudo nixos-rebuild switch --flake .#$(HOST)

gc:
	sudo nix-collect-garbage -d

agenix:
	nix shell github:ryantm/agenix

# Copy DMS' live settings back into the seed home/dms.nix installs on a fresh system
SEED = home/dms/seed
NIRI_DMS = alttab animations colors cursor input layout outputs windowrules wpblur
dms-pull:
	cp ~/.config/dms/settings.json ~/.config/dms/plugin_settings.json $(SEED)/config/dms/
	rm -rf $(SEED)/config/dms/profiles && cp -r ~/.config/dms/profiles $(SEED)/config/dms/
	for f in $(NIRI_DMS); do cp ~/.config/niri/dms/$$f.kdl $(SEED)/config/niri/dms/; done
	nix run nixpkgs#jq -- '{wallpaperPath, wallpaperTransition, wallpaperTransitionDuration, activeConfigProfile, configVersion}' \
		~/.local/state/dms/session.json > $(SEED)/state/dms/session.json
