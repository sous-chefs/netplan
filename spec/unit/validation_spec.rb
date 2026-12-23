# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/validation'

describe NetplanCookbook::Validation do
  around do |example|
    Dir.mktmpdir do |root|
      @root = root
      @dir = File.join(root, 'custom')
      FileUtils.mkdir_p(@dir)
      @path = File.join(@dir, '10-device.yaml')
      File.write(@path, 'original', perm: 0600)
      example.run
    end
  end

  it 'stages all layers and custom siblings, cleaning up on failure' do
    %w(lib etc run).each do |layer|
      dir = File.join(@root, layer, 'netplan')
      FileUtils.mkdir_p(dir)
      File.write(File.join(dir, 'global.yaml'), layer)
    end
    File.write(File.join(@dir, 'peer.yaml'), 'peer')
    staged = nil
    expect do
      described_class.stage(@path, 'bad', root: @root) do |dir|
        staged = dir
        %w(lib etc run).each do |layer|
          expect(File.read(File.join(dir, layer, 'netplan/global.yaml'))).to eq(layer)
        end
        expect(File.read(File.join(dir, 'etc/netplan/peer.yaml'))).to eq('peer')
        expect(File.read(File.join(dir, 'etc/netplan/10-device.yaml'))).to eq('bad')
        raise 'invalid YAML'
      end
    end.to raise_error('invalid YAML')
    expect(File.exist?(staged)).to be(false)
    expect(File.read(@path)).to eq('original')
    expect(File.stat(@path).mode & 0777).to eq(0600)
  end

  %w(lib run).each do |layer|
    it "stages changes in the #{layer} layer without altering persistent files" do
      %w(lib etc run).each do |source|
        dir = File.join(@root, source, 'netplan')
        FileUtils.mkdir_p(dir)
        File.write(File.join(dir, 'device.yaml'), source)
      end
      path = File.join(@root, layer, 'netplan/device.yaml')
      described_class.stage(path, 'changed', root: @root) do |dir|
        expect(File.read(File.join(dir, layer, 'netplan/device.yaml'))).to eq('changed')
        expect(File.read(File.join(dir, 'etc/netplan/device.yaml'))).to eq('etc')
      end
    end
  end

  it 'excludes a deleted device only from the candidate' do
    File.write(File.join(@dir, '20-bond.yaml'), 'references device')
    expect do
      described_class.stage(@path, nil, root: @root) do |dir|
        expect(File.exist?(File.join(dir, 'etc/netplan/10-device.yaml'))).to be(false)
        expect(File.exist?(File.join(dir, 'etc/netplan/20-bond.yaml'))).to be(true)
        raise 'device missing'
      end
    end.to raise_error('device missing')
    expect(File.read(@path)).to eq('original')
  end
end
