Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-24.04"
  config.vm.box_architecture = "arm64"

  config.vm.synced_folder ".", "/vagrant", disabled: true

  config.vm.define "runner" do |runner|
    runner.vm.hostname = "jfiglet-runner"
    runner.vm.network "private_network", ip: "192.168.56.10"

    runner.vm.provider "virtualbox" do |vb|
      vb.name = "jfiglet-runner"
      vb.memory = 2048
      vb.cpus = 2
    end
  end

  config.vm.define "server" do |server|
    server.vm.hostname = "jfiglet-server"
    server.vm.network "private_network", ip: "192.168.56.20"

    server.vm.provider "virtualbox" do |vb|
      vb.name = "jfiglet-server"
      vb.memory = 2048
      vb.cpus = 2
    end
  end
end