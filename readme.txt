## LINUX OS PROJECT: User Management Automation (SysOps Challenge)

## Project Overview:

This project automates the process of creating user accounts in a Linux environment.  
The script `create_users.sh` reads a text file (`users.txt`) containing usernames and group memberships.  
It then creates users, assigns groups, generates random passwords, and logs all actions securely.

## Features and Requirements:

- Reads user and group data from an input file formatted as:
  username; group1,group2,group3
- Skips empty lines and lines starting with `#`

- Creates:

  - A **primary group** with the same name as the user
  - A **home directory** `/home/username`
  - **Supplementary groups** as listed
- Generates a **random 12-character password**
- Saves credentials to `/var/secure/user_passwords.txt` (permissions 600)
- Logs all actions to `/var/log/user_management.log` (permissions 600)
- Handles existing users and groups gracefully
- Displays clear and informative messages

## Input Example (users.txt):

# Developer Team
light; sudo,dev,www-data
siyoni; sudo
manoj; dev,www-data

## How to Run:

1. Make the script executable:
   ```bash
   sudo chmod +x create_users.sh
   ```

2. Run the script with your input file:
   ```bash
   sudo ./create_users.sh users.txt
   ```

3. Check results:
   ```bash
   sudo cat /var/secure/user_passwords.txt
   sudo cat /var/log/user_management.log
   ls -ld /home/light /home/siyoni /home/manoj
   ```

## How It Works (Step-by-Step):

1. Validates input and ensures root privileges.  
2. Ensures `/var/secure` and `/var/log` directories exist with proper permissions.  
3. Reads each line from the input file:
   - Skips blank or comment lines.  
   - Extracts username and groups.  
   - Creates a primary group and user account.  
   - Adds user to extra groups.  
   - Generates a secure random password.  
   - Sets the password using `chpasswd`.  
   - Saves credentials and logs results.  
4. Repeats for all lines.  
5. Ends with summary log and file output.

## Security Considerations:

- Run script as **root (sudo)**.  
- The credentials file `/var/secure/user_passwords.txt` stores plaintext passwords — **rotate immediately after use**.  
- Restrict file permissions (`chmod 600`) to root.  
- Optionally, enforce password change on first login:
  ```bash
  sudo chage -d 0 username
  ```
- Use SSH key-based authentication for production servers.

## Output Files:

| File Path | Purpose | Permissions |
|------------|----------|-------------|
| `/var/secure/user_passwords.txt` | Stores usernames and generated passwords | 600 |
| `/var/log/user_management.log` | Logs script actions and errors | 600 |
| `/home/<username>` | User home directories | 700 |

## Verification Commands:

```bash
cat /etc/passwd | grep light
getent group dev
sudo cat /var/log/user_management.log
sudo cat /var/secure/user_passwords.txt
ls -ld /home/light /home/siyoni /home/manoj

## Output Screenshots:
### Screenshot 1- /var/secure/user_passwords.txt
![Screenshot 1](./Screenshot1.png)
## Screenshot 2- /var/log/user_management.log
![Screenshot 2](./Screenshot2.png)
## Screenshot 3- home directories (/home/light , etc.)
![Screenshot 3](./Screenshot3.png)


## Conclusion:
 The automation script successfully created and managed user accounts securely and efficiently, fulfilling all  
SysOps requirements.
