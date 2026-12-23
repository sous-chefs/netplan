# frozen_string_literal: true

require 'spec_helper'

describe 'mixed network renderers' do
  platform 'ubuntu', '24.04'
  step_into :netplan_ethernet, :netplan_wifi, :netplan_config

  recipe do
    netplan_ethernet 'lan0' do
      renderer 'networkd'
      interface_renderer 'networkd'
    end

    netplan_wifi 'wlan0' do
      filename '60-wifi.yml'
      dhcp4 true
      interface_renderer 'NetworkManager'
      access_points 'Office SSID' => { password: 'test-only', hidden: false }, 'Guest' => {}
    end
  end

  it 'keeps the device override separate from the global renderer' do
    lan = YAML.safe_load(chef_run.file('/etc/netplan/lan0.yaml').content).fetch('network')
    expect(lan['renderer']).to eq('networkd')
    expect(lan.dig('ethernets', 'lan0', 'renderer')).to eq('networkd')
    wifi = chef_run.file('/etc/netplan/60-wifi.yaml')
    expect(wifi.sensitive).to be(true)
    expect(wifi.mode).to eq('0600')
    network = YAML.safe_load(wifi.content).fetch('network')
    expect(network).not_to have_key('renderer')
    expect(network.dig('wifis', 'wlan0')).to eq(
      'renderer' => 'NetworkManager', 'dhcp4' => true,
      'access-points' => { 'Office SSID' => { 'password' => 'test-only', 'hidden' => false }, 'Guest' => {} }
    )
  end
end

describe 'netplan_tunnel' do
  platform 'ubuntu', '24.04'
  step_into :netplan_tunnel

  recipe do
    netplan_tunnel 'gre0' do
      tunnel_mode 'gre'
      local '192.0.2.1'
      remote '192.0.2.2'
      addresses ['198.51.100.1/30']
    end

    netplan_tunnel 'vx0' do
      tunnel_mode 'vxlan'
      id 42
      link 'eth0'
      remote '192.0.2.3'
      port 4789
      config 'mac-learning': false
    end
  end

  it 'keeps mode separate from file permissions and renders tunnel-specific settings' do
    gre = chef_run.find_resource(:netplan_config, 'gre0')
    expect(gre.mode).to eq('0600')
    expect(gre.config.dig('network', 'tunnels', 'gre0')).to eq(
      'mode' => 'gre', 'local' => '192.0.2.1', 'remote' => '192.0.2.2', 'addresses' => ['198.51.100.1/30']
    )
    vx = chef_run.find_resource(:netplan_config, 'vx0')
    expect(vx.config.dig('network', 'tunnels', 'vx0')).to eq(
      'mode' => 'vxlan', 'id' => 42, 'link' => 'eth0', 'remote' => '192.0.2.3', 'port' => 4789, 'mac-learning' => false
    )
  end
end

describe 'removing network devices' do
  platform 'ubuntu', '24.04'
  step_into :netplan_tunnel, :netplan_wifi

  recipe do
    netplan_tunnel 'gre0' do
      action :delete
    end
    netplan_wifi 'wlan0' do
      action :delete
    end
  end

  it { is_expected.to delete_netplan_config('gre0') }
  it { is_expected.to delete_netplan_config('wlan0') }
end

describe 'invalid VXLAN' do
  platform 'ubuntu', '24.04'
  step_into :netplan_tunnel
  recipe do
    netplan_tunnel 'vx0' do
      tunnel_mode 'vxlan'
    end
  end

  it 'requires a network identifier' do
    expect { chef_run }.to raise_error(ArgumentError, /VXLAN requires an id/)
  end
end
