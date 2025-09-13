#========---------!/bin/bash

#========--------- provision-db-centos.sh
#========--------- Provisioning script for CentOS 9 Database Server

set -e

echo "=========================================="
echo "Starting Database Server Provisioning"
echo "=========================================="

#========--------- Update system packages
echo "Updating system packages..."
dnf update -y

#========--------- Install MySQL 8.0 repository
echo "Installing MySQL 8.0 repository..."
#========--------- Import all necessary MySQL GPG keys
rpm --import https://repo.mysql.com/RPM-GPG-KEY-mysql-2022
rpm --import https://repo.mysql.com/RPM-GPG-KEY-mysql-2023

#========--------- Add MySQL repository
echo "Adding MySQL repository..."
dnf install -y https://repo.mysql.com/mysql80-community-release-el9-1.noarch.rpm

#========--------- Install MySQL server (with --nogpgcheck as fallback)
echo "Installing MySQL 8.0 server..."
dnf install -y mysql-community-server --nogpgcheck

#========--------- Start and enable MySQL service
echo "Starting MySQL service..."
systemctl start mysqld
systemctl enable mysqld

#========--------- Get temporary root password
TEMP_PASSWORD=$(grep 'temporary password' /var/log/mysqld.log | awk '{print $NF}')
echo "Temporary MySQL root password: $TEMP_PASSWORD"

#========--------- Set new root password and secure installation
NEW_ROOT_PASSWORD="RootPass123!"
echo "Setting up MySQL root password and security..."

mysql --connect-expired-password -uroot -p"$TEMP_PASSWORD" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '$NEW_ROOT_PASSWORD';
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test_%';
FLUSH PRIVILEGES;
EOF

#========--------- Create demo database and user
echo "Creating demo database and user..."
mysql -uroot -p"$NEW_ROOT_PASSWORD" <<EOF
CREATE DATABASE IF NOT EXISTS demo_db;
CREATE USER IF NOT EXISTS 'demo_user'@'%' IDENTIFIED BY 'DemoPass123!';
GRANT ALL PRIVILEGES ON demo_db.* TO 'demo_user'@'%';
FLUSH PRIVILEGES;
EOF

#========--------- Execute database setup scripts (with debug output)
if [ -f /vagrant/database/create-table.sql ]; then
    echo "Found /vagrant/database/create-table.sql - Creating users table from /vagrant/database/..."
    mysql -uroot -p"$NEW_ROOT_PASSWORD" < /vagrant/database/create-table.sql
else
    echo "No create-table.sql found in /database/ or /vagrant/database/"
    ls -la /vagrant/ 2>/dev/null || echo "/vagrant/ not accessible"
    ls -la /database/ 2>/dev/null || echo "/database/ not accessible"
fi

if [ -f /vagrant/database/insert-demo-data.sql ]; then
    echo "Found /vagrant/database/insert-demo-data.sql - Inserting demo data from /vagrant/database/..."
    mysql -uroot -p"$NEW_ROOT_PASSWORD" < /vagrant/database/insert-demo-data.sql
else
    echo "No insert-demo-data.sql found in /database/ or /vagrant/database/"
fi

#========--------- Configure MySQL to accept connections from private network
echo "Configuring MySQL for remote connections..."
#========--------- Backup original config
cp /etc/my.cnf /etc/my.cnf.backup

#========--------- Add configuration for remote access
cat >> /etc/my.cnf <<EOF

[mysqld]
bind-address = 0.0.0.0
port = 3306
EOF

#========--------- Configure firewall to allow MySQL connections
echo "Configuring firewall..."
systemctl start firewalld
systemctl enable firewalld
firewall-cmd --permanent --add-port=3306/tcp
firewall-cmd --permanent --add-rich-rule="rule family='ipv4' source address='192.168.56.0/24' port protocol='tcp' port='3306' accept"
firewall-cmd --reload

#========--------- Restart MySQL to apply configuration changes
echo "Restarting MySQL service..."
systemctl restart mysqld

#========--------- Verify installation
echo "Verifying MySQL installation..."
mysql -uroot -p"$NEW_ROOT_PASSWORD" -e "SELECT VERSION();"
mysql -uroot -p"$NEW_ROOT_PASSWORD" -e "SHOW DATABASES;"

#========--------- Only check users table if it exists
mysql -uroot -p"$NEW_ROOT_PASSWORD" demo_db -e "SHOW TABLES;" 2>/dev/null || echo "No tables found in demo_db"

#========--------- Display connection information
echo "=========================================="
echo "Database Server Setup Complete!"
echo "=========================================="
echo "MySQL Root Password: $NEW_ROOT_PASSWORD"
echo "Demo User: demo_user"
echo "Demo Password: DemoPass123!"
echo "Database: demo_db"
echo ""
echo "Connection from host machine:"
echo "mysql -h localhost -P 3307 -u demo_user -p demo_db"
echo ""
echo "Connection from web server (192.168.56.10):"
echo "mysql -h 192.168.56.20 -u demo_user -p demo_db"
echo "=========================================="