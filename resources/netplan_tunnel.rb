# frozen_string_literal: true

provides :netplan_tunnel
unified_mode true

use '_partial/_config'
use '_partial/_interface'

property :tunnel_mode, String, equal_to: %w(gre vxlan), required: [:create]
property :local, String
property :remote, String
property :id, Integer, callbacks: { 'must be between 1 and 16777215' => proc { |id| (1..16777215).cover?(id) } }
property :link, String
property :port, Integer, callbacks: { 'must be between 1 and 65535' => proc { |port| (1..65535).cover?(port) } }

default_action :create

action :create do
  if new_resource.tunnel_mode == 'vxlan'
    raise ArgumentError, 'VXLAN requires an id' unless new_resource.id
  else
    raise ArgumentError, 'GRE requires local and remote addresses' unless new_resource.local && new_resource.remote
    raise ArgumentError, 'id, link and port are VXLAN options' if new_resource.id || new_resource.link || new_resource.port
  end

  interface_config = common_interface_config(new_resource)
  interface_config['mode'] = new_resource.tunnel_mode
  interface_config['local'] = new_resource.local
  interface_config['remote'] = new_resource.remote
  interface_config['id'] = new_resource.id
  interface_config['link'] = new_resource.link
  interface_config['port'] = new_resource.port

  netplan_config new_resource.name do
    filename new_resource.filename
    config_dir new_resource.config_dir
    owner new_resource.owner
    group new_resource.group
    mode new_resource.mode
    install_package new_resource.install_package
    validate_config new_resource.validate_config
    apply new_resource.apply
    apply_command new_resource.apply_command
    config netplan_document('tunnels', new_resource.name, interface_config, new_resource.config, new_resource.renderer)
  end
end

action :delete do
  netplan_config new_resource.name do
    filename new_resource.filename
    config_dir new_resource.config_dir
    validate_config new_resource.validate_config
    apply new_resource.apply
    apply_command new_resource.apply_command
    action :delete
  end
end

action_class do
  include NetplanCookbook::Helpers
end
