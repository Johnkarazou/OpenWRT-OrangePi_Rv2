REQUIRE_IMAGE_METADATA=1

export_partdevice_by_name() {
	local var="$1" partname="$2"
	local uevent line MAJOR MINOR DEVNAME DEVTYPE DISKSEQ PARTN PARTNAME PARTUUID

	for uevent in /sys/class/block/*/uevent; do
		while read line; do
			export -n "$line"
		done < "$uevent"
		if [ "$BOOTDEV_DISKSEQ" = "$DISKSEQ" -a -b "/dev/$DEVNAME" ]; then
			if [ "$PARTNAME" = "$partname" -a "$DEVTYPE" = "partition" ]; then
				export "$var=$DEVNAME"
				return 0
			fi
		fi
	done

	return 1
}

platform_check_image() {
	v "Running on board: $(board_name)"

	legacy_sdcard_check_image "$1"
}

# bootfs "start size" (sectors) from the partition table on the disk itself
spacemit_bootfs_on_disk() { # <diskdev>
	partx -g -o START,SECTORS,NAME "/dev/$1" 2>/dev/null | awk '$3 == "bootfs" { print $1, $2; exit }'
}

# After a full image write the kernel may still hold the old rootfs
# partition (busy: the overlay loop device sits on it). If the new, bigger
# bootfs overlaps it, the kernel cannot add the new bootfs and the settings
# used to be lost. Use the kernel partition only if it matches the disk,
# otherwise reach bootfs through a loop device at its on-disk offset.
platform_copy_config() {
	local diskdev partdev dev loopdev start size

	export_bootdevice && export_partdevice diskdev 0 || {
		v "ERROR: Unable to determine the boot disk, settings will be lost"
		return
	}
	read start size <<-EOT
	$(spacemit_bootfs_on_disk "$diskdev")
	EOT

	if export_partdevice_by_name partdev "bootfs" && {
		[ -z "$start" ] || {
			[ "$(cat /sys/class/block/$partdev/start)" = "$start" ] &&
			[ "$(cat /sys/class/block/$partdev/size)" = "$size" ]
		}
	}; then
		dev="/dev/$partdev"
	elif [ -n "$start" ] && command -v losetup >/dev/null; then
		loopdev="$(losetup -f --show -o $((start * 512)) --sizelimit $((size * 512)) "/dev/$diskdev")"
		dev="$loopdev"
	fi

	if [ -z "$dev" ]; then
		v "ERROR: Unable to find the partition to store the configuration on"
		return
	fi

	v "Storing the configuration on $dev"
	if mount -t vfat -o rw,noatime "$dev" /mnt; then
		cp -af "$UPGRADE_BACKUP" "/mnt/$BACKUP_FILE"
		sync
		if [ "$(md5sum < "$UPGRADE_BACKUP")" = "$(md5sum < "/mnt/$BACKUP_FILE" 2>/dev/null)" ]; then
			v "Configuration stored ($(wc -c < "$UPGRADE_BACKUP") bytes)"
		else
			v "ERROR: storing the configuration on $dev failed, settings will be lost"
		fi
		umount /mnt
	else
		v "ERROR: cannot mount $dev, settings will be lost"
	fi
	[ -n "$loopdev" ] && losetup -d "$loopdev"
}

# The settings backup is stored on the image's bootfs partition next to
# the kernel. If it does not fit, the old settings would be silently lost
# after the image is written, so refuse before writing anything.
spacemit_check_backup_fits() { # <image>
	local diskdev part start size need avail

	[ -n "$UPGRADE_BACKUP" ] && [ -f "$UPGRADE_BACKUP" ] || return 0
	export_bootdevice && export_partdevice diskdev 0 || return 0

	rm -f /tmp/partmap.bootdisk /tmp/partmap.image
	( legacy_sdcard_get_partitions "$1" "$diskdev" ) >/dev/null 2>&1
	[ -f /tmp/partmap.image ] || return 0

	# bootfs is partition 4 in every K1 image layout
	read part start size <<-EOT
	$(awk '$1 == 4' /tmp/partmap.image)
	EOT
	rm -f /tmp/partmap.bootdisk /tmp/partmap.image
	[ -n "$size" ] || return 0

	need=$(wc -c < "$UPGRADE_BACKUP")
	# keep 16 MiB for the kernel FIT image and FAT overhead
	avail=$(( size * 512 - 16 * 1024 * 1024 ))
	if [ "$need" -gt "$avail" ]; then
		v "ERROR: settings backup is $((need / 1048576)) MiB, but only $((avail / 1048576)) MiB fit on the new bootfs."
		v "Nothing was written. Shrink /etc/sysupgrade.conf (large data such as /www) or upgrade without keeping settings."
		return 1
	fi
	v "Settings backup: $((need / 1048576)) MiB of $((avail / 1048576)) MiB available on bootfs"
	return 0
}

platform_do_upgrade() {
	spacemit_check_backup_fits "$1" || exit 1
	legacy_sdcard_do_upgrade "$1"
}
