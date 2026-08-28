#!/bin/bash

# snapshot.sh: Offer to create a btrfs snapshot (via timeshift or snapper) before the update
# https://github.com/Antiz96/arch-update
# SPDX-License-Identifier: GPL-3.0-or-later

# Only run if the snapshot feature is enabled in the arch-update.conf configuration file
# shellcheck disable=SC2154
if [ -z "${no_snapshot}" ]; then
	# Check that the root filesystem is on btrfs (otherwise snapshots don't make sense)
	# shellcheck disable=SC2154
	if [ "$(findmnt -no FSTYPE /)" != "btrfs" ]; then
		info_msg "$(eval_gettext "The root filesystem is not on btrfs, skipping the snapshot step\n")"
	else
		# Check for an available snapshot tool (and whether snapshots are configured)
		if command -v timeshift > /dev/null && [ -s /etc/timeshift/timeshift.json ]; then
			snapshot_tool="timeshift"
		elif command -v snapper > /dev/null && snapper -c root list > /dev/null 2>&1; then
			snapshot_tool="snapper"
		fi

		# shellcheck disable=SC2154
		if [ -z "${snapshot_tool}" ]; then
			warning_msg "$(eval_gettext "A btrfs filesystem has been detected, but no configured snapshot tool (timeshift or snapper) has been found\nSkipping the snapshot step\n")"
		else
			main_msg "$(eval_gettext "Snapshot:\nA btrfs filesystem with \${snapshot_tool} support has been detected\n")"
			ask_msg "$(eval_gettext "Would you like to create a \${snapshot_tool} snapshot of the system before updating? [Y/n]")"

			# shellcheck disable=SC2154
			case "${answer}" in
				"$(eval_gettext "Y")"|"$(eval_gettext "y")"|"")
					echo
					main_msg "$(eval_gettext "Creating Snapshot...\n")"

					# shellcheck disable=SC2154
					if [ "${snapshot_tool}" == "timeshift" ]; then
						if "${su_cmd}" timeshift --create --comments "Arch-Update pre-update snapshot"; then
							echo
							info_msg "$(eval_gettext "The snapshot has been created\n")"
						else
							echo
							error_msg "$(eval_gettext "An error has occurred during the snapshot creation\nThe update has been aborted\n")" && quit_msg
							exit 5
						fi
					elif [ "${snapshot_tool}" == "snapper" ]; then
						if "${su_cmd}" snapper -c root create --description "Arch-Update pre-update snapshot"; then
							echo
							info_msg "$(eval_gettext "The snapshot has been created\n")"
						else
							echo
							error_msg "$(eval_gettext "An error has occurred during the snapshot creation\nThe update has been aborted\n")" && quit_msg
							exit 5
						fi
					fi
				;;
				*)
					echo
					info_msg "$(eval_gettext "The snapshot hasn't been created\n")"
				;;
			esac
		fi
	fi
fi
