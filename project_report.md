LINUX OS PROJECT
**Student:** Usha Sree Emmadi  

## Project Title
**User Management Automation (SysOps Challenge)**

## 1. Purpose

The purpose of this project is to automate the user account setup process in a Linux environment.  
The script automatically creates user accounts, assigns groups, generates secure passwords,  
and maintains logs and credential files. This helps system administrators save time and ensures consistent configurations.

## 2. Design Overview

The automation script reads usernames and group memberships from an input text file.  
It processes each entry to create or update users, assign groups, set permissions,  
generate passwords, and store results securely in log and credential files.

## 3. Step-by-Step Process

1. Run the script as root:  
   ```bash
   sudo ./create_users.sh users.txt
   ```
2. Validate the input file and secure directories.  
3. Read each line from `users.txt`.  
4. Skip empty and comment lines.  
5. Create or verify user groups.  
6. Add users to supplementary groups.  
7. Generate 12-character random passwords.  
8. Set user passwords.  
9. Save credentials and logs securely.

## 4. Example Usage

**Input file (`users.txt`):**
```
# Developer Team
light; sudo,dev,www-data
siyoni; sudo
manoj; dev,www-data
```

**Run the script:**
```bash
sudo ./create_users.sh users.txt
```

**Output files generated:**
- `/var/secure/user_passwords.txt`
- `/var/log/user_management.log`


## 5. Security Considerations

- Run as **root**.  
- Restrict access to credential and log files (`chmod 600`).  
- Rotate passwords immediately after provisioning.  
- Optionally enforce password change at first login:
  ```bash
  sudo chage -d 0 username
  ```
- For production: prefer **SSH key authentication** instead of passwords.

##  6. Output Verification Commands

```bash
cat /etc/passwd | grep light
getent group dev
sudo cat /var/log/user_management.log
sudo cat /var/secure/user_passwords.txt
ls -ld /home/light /home/siyoni /home/manoj
```
## 7. output Screenshots
### Screenshot 1- /var/secure/user_passwords.txt
![Screenshot 1](./Screenshot1.png)
## Screenshot 2- /var/log/user_management.log
![Screenshot 2](./Screenshot2.png)
## Screenshot 3- home directories (/home/light , etc.)
![Screenshot 3](./Screenshot3.png)

## 8. Conclusion

The `create_users.sh` script successfully automates the creation and management of user accounts on Linux systems.  
It provides security, repeatability, and detailed logging for system administrators.

## Project Files

| File Name | Description |
|------v------|-------------|
| `create_users.sh` | Main bash automation script |
| `users.txt` | Input file containing user and group data |
| `README.txt` | Documentation for usage and explanation |
| `Project_Report.md` | Markdown version of the project report |
| `/var/secure/user_passwords.txt` | Stores generated passwords |
| `/var/log/user_management.log` | Logs script actions and errors |

**Author:** Usha Sree Emmadi  
**Course:** Linux OS / DevOps  
 