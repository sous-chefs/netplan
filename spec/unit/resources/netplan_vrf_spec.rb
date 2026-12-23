# frozen_string_literal: true

require 'spec_helper'

describe 'netplan VRF and Ethernet settings' do
  platform 'ubuntu', '24.04'
  step_into :netplan_ethernet, :netplan_vrf
  recipe do
    netplan_ethernet 'eth0' do
      wakeonlan false
    end
    netplan_ethernet 'eth1' do
      wakeonlan true
    end
    netplan_vrf 'blue' do
      table 100
      interfaces %w(eth0 eth1)
      routes [{ to: 'default', via: '192.0.2.1' }]
      routing_policy [{ from: '192.0.2.0/24', priority: 10 }]
    end
    netplan_vrf 'old' do
      filename '80-old.yaml'
      action :delete
    end
  end

  it 'preserves explicit wake-on-LAN flags' do
    %w(eth0 eth1).each_with_index do |name, index|
      config = chef_run.find_resource(:netplan_config, name).config
      expect(config.dig('network', 'ethernets', name, 'wakeonlan')).to eq(index == 1)
    end
  end

  it 'sets the VRF table once for both routes and policy rules' do
    config = chef_run.find_resource(:netplan_config, 'blue').config
    expect(config.dig('network', 'vrfs', 'blue')).to eq(
      'table' => 100, 'interfaces' => %w(eth0 eth1),
      'routes' => [{ 'to' => 'default', 'via' => '192.0.2.1' }],
      'routing-policy' => [{ 'from' => '192.0.2.0/24', 'priority' => 10 }]
    )
  end

  it { is_expected.to delete_netplan_config('old').with(filename: '80-old.yaml') }
end

describe 'invalid VRF table' do
  platform 'ubuntu', '24.04'
  step_into :netplan_vrf
  recipe do
    netplan_vrf 'blue' do
      table 0
    end
  end

  it 'rejects zero before writing' do
    expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /table/)
  end
end
