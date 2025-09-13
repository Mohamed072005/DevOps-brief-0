
Vagrant.configure("2") do |config|
  

  config.vm.define "web" do |web|

    web.vm.box = "generic/ubuntu2204"
    web.vm.hostname = "web-server"


    web.vm.network "public_network", dev: "wlp113s0"
    web.vm.network "private_network", ip: "192.168.56.10"

    web.vm.synced_folder "./brief-2/", "/var/www/html/",
                          type: "rsync",
                          rsync__exclude: [".git/", "node_modules/", ".DS_Store"],
                          owner: "www-data",
                          group: "www-data"
    
    web.vm.provider "libvirt" do |libvirt|
      libvirt.title = "Webserver-Ubuntu2404"
      libvirt.memory = 1024
      libvirt.cpus = 1
      libvirt.driver = "kvm"
    end

    web.vm.provision "shell", path: "scripts/provision-web-ubuntu.sh"
  end


  config.vm.define "db" do |db|
    db.vm.box = "generic/centos9s"
    db.vm.hostname = "db-server"

    # Fixed network configuration syntax
    db.vm.network "private_network", ip: "192.168.56.20"
    # Port forwarding for MySQL access from host machine
    db.vm.network "forwarded_port", guest: 3306, host: 3307

    db.vm.synced_folder "./database/", "/vagrant/database",
                          type: "rsync",
                          owner: "root",
                          group: "root"

    # Fixed provider block - should be db.vm.provider, not web.vm.provider
    db.vm.provider "libvirt" do |libvirt|
      libvirt.title = "Dbserver-centos9s"
      libvirt.memory = 2048
      libvirt.cpus = 2
      libvirt.driver = "kvm"
    end

    # Fixed provision script - should point to CentOS/database script, not web ubuntu script
    db.vm.provision "shell", path: "scripts/provision-db-centos.sh"
  end
end
