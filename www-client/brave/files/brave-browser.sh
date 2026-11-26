#!/bin/bash
# Copyright 2026 Stllok <osustllok@gmail.com>
# Distributed under the terms of the GNU General Public License v2

export CHROME_WRAPPER="$(readlink -f "$0")"
HERE="$(dirname "${CHROME_WRAPPER}")"

xdg_app_dir="${XDG_DATA_HOME:-${HOME}/.local/share/applications}"
mkdir -p "${xdg_app_dir}"
[[ -f "${xdg_app_dir}/mimeapps.list" ]] || touch "${xdg_app_dir}/mimeapps.list"

export CHROME_VERSION_EXTRA="stable"
export GNOME_DISABLE_CRASH_DIALOG=SET_BY_GOOGLE_CHROME

BRAVE_USER_FLAGS=()
for flags_file in \
	"@EPREFIX@/etc/brave/flags.conf" \
	"${XDG_CONFIG_HOME:-${HOME}/.config}/brave-flags.conf"; do
	if [[ -r "${flags_file}" ]]; then
		while IFS= read -r line; do
			# Strip comments and blank lines.
			[[ "${line}" =~ ^[[:space:]]*(#|$) ]] && continue
			# shellcheck disable=SC2206
			BRAVE_USER_FLAGS+=( ${line} )
		done < "${flags_file}"
	fi
done

exec "${HERE}/brave" "${BRAVE_USER_FLAGS[@]}" "$@"
