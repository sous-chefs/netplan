# frozen_string_literal: true

netplan_install 'default'

netplan_config '10-chef-raw' do
  install_package false
  config(
    network: {
      version: 2,
      renderer: 'networkd',
      ethernets: {
        chefraw0: {
          dhcp4: false,
          optional: true,
        },
      },
    }
  )
end

netplan_ethernet 'chefeth0' do
  filename '20-chef-ethernet.yaml'
  install_package false
  renderer 'networkd'
  dhcp4 true
  optional true
end

netplan_bridge 'chefbr0' do
  filename '30-chef-bridge.yaml'
  install_package false
  renderer 'networkd'
  interfaces ['chefeth0']
  dhcp4 false
  optional true
end

netplan_config '35-chef-bond-members' do
  install_package false
  config(
    network: {
      version: 2,
      renderer: 'networkd',
      ethernets: {
        chefeth1: {
          dhcp4: false,
          optional: true,
        },
        chefeth2: {
          dhcp4: false,
          optional: true,
        },
      },
    }
  )
end

netplan_bond 'chefbond0' do
  filename '40-chef-bond.yaml'
  install_package false
  renderer 'networkd'
  interfaces %w(chefeth1 chefeth2)
  parameters mode: 'active-backup', 'mii-monitor-interval': 100
  dhcp4 false
  optional true
end

netplan_vlan 'chefvlan40' do
  filename '50-chef-vlan.yaml'
  install_package false
  renderer 'networkd'
  id 40
  link 'chefbond0'
  dhcp4 false
end

netplan_wifi 'chefwifi0' do
  filename '60-chef-wifi.yml'
  install_package false
  interface_renderer 'NetworkManager'
  dhcp4 true
  access_points 'Guest' => {}
end

netplan_tunnel 'chefgre0' do
  filename '70-chef-gre.yaml'
  install_package false
  tunnel_mode 'gre'
  local '192.0.2.1'
  remote '192.0.2.2'
end

netplan_tunnel 'chefvx0' do
  filename '80-chef-vxlan.yaml'
  install_package false
  tunnel_mode 'vxlan'
  id 42
  link 'chefeth0'
  remote '192.0.2.3'
  port 4789
end

netplan_ethernet 'chefwake0' do
  filename '85-chef-wake.yaml'
  install_package false
  match macaddress: '02:00:00:00:00:99'
  wakeonlan true
end

netplan_vrf 'chefvrf0' do
  filename '90-chef-vrf.yaml'
  install_package false
  table 100
  interfaces ['chefwake0']
end
