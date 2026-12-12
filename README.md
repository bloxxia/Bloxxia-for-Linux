# Bloxxia for Linux

Scripts to easily install and uninstall **Bloxxia Player** and **Bloxxia Studio** on Linux directly via terminal.

---

## Requirements
Before running the scripts, make sure you have the following dependencies installed:
* **Wine** (`wine`)
* **cURL** (`curl`)
* **p7zip** (`p7zip-full` / `p7zip`) — *Required for Bloxxia Studio*
* **ImageMagick** (`imagemagick`) — *Optional, used to convert/resize the extracted Studio icon*
* **On minimal/WM-only distros like Arch or Void, make sure you have xdg-utils.**

---

## Bloxxia Player

### Install
Download [BloxxiaPlayerInstall.sh](BloxxiaPlayerInstall.sh).  
Open a terminal *(Do not run as `root`/`sudo`.)* and run:
```bash
chmod +x BloxxiaPlayerInstall.sh
./BloxxiaPlayerInstall.sh
```

### Uninstall
To remove Bloxxia Player, run the uninstaller from your application menu or run `bloxxia-uninstall` *(Do not run as `root`/`sudo`.)* in your terminal.

---

## Bloxxia Studio

### Install
Download [BloxxiaStudioInstall.sh](BloxxiaStudioInstall.sh).  
Open a terminal *(Do not run as `root`/`sudo`.)* and run:
```bash
chmod +x BloxxiaStudioInstall.sh
./BloxxiaStudioInstall.sh
```

### Uninstall
To remove Bloxxia Studio, run the uninstaller from your application menu or run `bloxxiastudio-uninstall` *(Do not run as `root`/`sudo`.)* in your terminal.

---

### Credits
All credits goes to @herpailurus on discord for making this.

---

## License
This project is licensed under the **BSD 3-Clause License** - see the [LICENSE](LICENSE) file for details.
