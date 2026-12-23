# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

describe 'netplan_config' do
  step_into :netplan_config
  platform 'ubuntu', '24.04'

  context 'with default validation and no apply' do
    recipe do
      netplan_config '10-static' do
        config(
          network: {
            version: 2,
            ethernets: {
              eth0: {
                dhcp4: false,
                addresses: ['192.0.2.10/24'],
                nameservers: {
                  addresses: ['192.0.2.53'],
                },
              },
            },
          }
        )
      end
    end

    it { is_expected.to install_netplan_install('default') }

    it 'writes a root-only YAML fragment' do
      expect(chef_run).to create_file('/etc/netplan/10-static.yaml')
        .with(owner: 'root', group: 'root', mode: '0600')

      rendered = YAML.safe_load(chef_run.file('/etc/netplan/10-static.yaml').content)
      expect(rendered).to eq(
        'network' => {
          'version' => 2,
          'ethernets' => {
            'eth0' => {
              'dhcp4' => false,
              'addresses' => ['192.0.2.10/24'],
              'nameservers' => {
                'addresses' => ['192.0.2.53'],
              },
            },
          },
        }
      )
    end

    it 'validates changed config without applying live networking by default' do
      expect(chef_run).to run_ruby_block('validate candidate for /etc/netplan/10-static.yaml')
      expect(chef_run).not_to run_ruby_block('netplan generate for /etc/netplan/10-static.yaml')
      expect(chef_run).to_not run_ruby_block('netplan apply for /etc/netplan/10-static.yaml')

      file = chef_run.file('/etc/netplan/10-static.yaml')
      marker = NetplanCookbook::PendingApply.new(Chef::Config[:file_cache_path], 'netplan generate', file.path, phase: :generate).marker
      expect(file).to notify("file[#{marker}]").to(:create).immediately
    end
  end

  context 'with a custom filename and apply enabled' do
    recipe do
      netplan_config 'static-lan' do
        filename '50-lan.yml'
        apply true
        apply_command 'netplan apply'
        config('network' => { 'version' => 2 })
      end
    end

    it 'notifies apply after validation' do
      expect(chef_run).to create_file('/etc/netplan/50-lan.yaml')
      marker = NetplanCookbook::PendingApply.new(Chef::Config[:file_cache_path], 'netplan apply', '/etc/netplan/50-lan.yaml').marker

      expect(chef_run).not_to create_file('/etc/netplan/50-lan.yml')
      expect(chef_run.ruby_block('netplan generate for /etc/netplan/50-lan.yaml')).to notify("file[#{marker}]").to(:create).immediately
    end
  end

  context 'after live generation failed' do
    recipe do
      netplan_config '10-retry.yaml' do
        config network: { version: 2 }
      end
    end

    before do
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:exist?).with('/etc/netplan/10-retry.yaml').and_return(true)
      allow(File).to receive(:exist?).with(/netplan-.*\.pending$/).and_return(true)
      allow(File).to receive(:read).and_call_original
      allow(File).to receive(:read).with('/etc/netplan/10-retry.yaml').and_return(YAML.dump('network' => { 'version' => 2 }))
    end

    it 'retries with unchanged bytes when generation is pending' do
      expect(chef_run).not_to run_ruby_block('validate candidate for /etc/netplan/10-retry.yaml')
      expect(chef_run).to run_ruby_block('netplan generate for /etc/netplan/10-retry.yaml')
    end
  end

  context 'with deferred apply' do
    recipe do
      %w(ethernet bond vlan).each do |fragment|
        netplan_config fragment do
          validate_config false
          apply :deferred
          apply_command 'test-only'
          config network: { version: 2 }
        end
      end
    end

    it 'queues a single apply for the shared command' do
      chef_run
      marker = NetplanCookbook::PendingApply.new(Chef::Config[:file_cache_path], 'test-only').marker
      %w(ethernet bond vlan).each do |fragment|
        expect(chef_run.file("/etc/netplan/#{fragment}.yaml")).to notify("file[#{marker}]").to(:create).immediately
      end
      expect(chef_run.resource_collection.select { |r| r.name == "deferred apply #{marker}" }.length).to eq(1)
    end
  end

  context 'with action :delete' do
    recipe do
      netplan_config '10-static.yml' do
        action :delete
      end
    end

    before do
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:read).and_call_original
      allow(File).to receive(:exist?).with('/etc/netplan/10-static.yaml').and_return(true)
      allow(File).to receive(:read).with('/etc/netplan/10-static.yaml').and_return('old')
    end

    it { is_expected.to run_ruby_block('validate candidate for /etc/netplan/10-static.yaml') }
    it { is_expected.to delete_file('/etc/netplan/10-static.yaml') }
  end
end

[:create, :delete].each do |operation|
  describe "legacy .yml conflict on #{operation}" do
    platform 'ubuntu', '24.04'
    step_into :netplan_config
    recipe do
      netplan_config 'legacy.yml' do
        config network: { version: 2 }
        action operation
      end
    end

    it 'refuses to touch either name when a legacy file is present' do
      allow(File).to receive(:exist?).and_call_original
      allow(File).to receive(:exist?).with('/etc/netplan/legacy.yml').and_return(true)
      allow(File).to receive(:exist?).with('/etc/netplan/legacy.yaml').and_return(true)
      expect { chef_run }.to raise_error(ArgumentError, /Review and move legacy/)
    end
  end
end
