# Sprig command set

This document defines the intended command-line interface. It distinguishes commands that work in the current real-mode bootstrap from commands that depend on kernel subsystems not yet implemented.

## Available in the current bootstrap

| Command | Purpose | Current behavior |
| --- | --- | --- |
| `help` | List commands | Implemented |
| `clear` | Clear the screen | Implemented |
| `ver` | Show OS/build information | Implemented |
| `echo TEXT` | Print text | Implemented |
| `mem` | Show conventional memory | Implemented via BIOS INT 12h |
| `time` | Read real-time clock | Implemented via CMOS |
| `date` | Read date from CMOS | Implemented via CMOS |
| `cpu` | Show CPU vendor | Implemented via CPUID |
| `disk` | Probe BIOS boot drive | Implemented via INT 13h |
| `install` | Show installation status | Status message only; no installer yet |
| `kernel` | Load and enter the native x86-64 kernel | Implemented; fixed floppy-image layout |
| `reboot` | Restart machine | Implemented via BIOS reset vector |
| `halt` | Stop the processor | Implemented |

The current shell uses BIOS services. Values such as conventional memory and BIOS drive information are not a complete inventory of installed hardware or usable RAM.

## Planned filesystem and storage commands

| Command | Purpose |
| --- | --- |
| `ls [PATH]` | List directory contents |
| `cd PATH` | Change current directory |
| `pwd` | Print current directory |
| `cat FILE` | Display a text file |
| `less FILE` | Paginated file viewer |
| `write FILE TEXT` | Create or replace a text file |
| `touch FILE` | Create an empty file |
| `mkdir PATH` | Create a directory |
| `rmdir PATH` | Remove an empty directory |
| `rm FILE` | Remove a file |
| `cp SOURCE DEST` | Copy a file |
| `mv SOURCE DEST` | Move or rename a file |
| `find PATH NAME` | Find files |
| `df` | Show mounted filesystem capacity |
| `disks` | List detected storage devices |
| `partitions [DISK]` | List disk partitions |
| `mount DEVICE PATH` | Mount a filesystem |
| `umount PATH` | Unmount a filesystem |
| `mkfs DEVICE TYPE` | Create a filesystem; destructive |
| `fsck DEVICE` | Check a filesystem |

## Planned system and diagnostics commands

| Command | Purpose |
| --- | --- |
| `sysinfo` | OS, architecture and firmware summary |
| `uptime` | Time since boot |
| `free` | Physical and virtual memory summary |
| `ps` | List processes |
| `top` | Live process and resource view |
| `kill PID` | Request process termination |
| `lspci` | List PCI devices |
| `lsusb` | List USB devices |
| `drivers` | List loaded drivers |
| `dmesg` | View kernel log |
| `settings` | Open system settings |
| `services` | List system services |
| `reboot` | Restart the system |
| `shutdown` | Shut down the system |

## Planned networking commands

| Command | Purpose |
| --- | --- |
| `ip` | Show or configure network interfaces |
| `dhcp [INTERFACE]` | Request network configuration |
| `ping HOST` | Test network reachability |
| `nslookup HOST` | Query DNS |
| `fetch URL` | Download a resource |

## Planned package commands

The package manager will use a single command family:

| Command | Purpose |
| --- | --- |
| `pkg update` | Refresh package indexes |
| `pkg search QUERY` | Search available packages |
| `pkg info NAME` | Show package metadata |
| `pkg install NAME` | Install a package |
| `pkg remove NAME` | Remove a package |
| `pkg list` | List installed packages |
| `pkg upgrade` | Upgrade installed packages |

## Interface conventions

- Commands and paths are case-insensitive only if the filesystem supports that behavior; the initial design assumes command names are lowercase.
- Commands return a nonzero status on failure once process and shell status support exists.
- Destructive operations must identify the target and request explicit confirmation.
- The shell will support quoting and escaped spaces before commands accept complex paths or free-form arguments.
- Help output must distinguish built-in commands from external programs.
