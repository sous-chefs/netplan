# frozen_string_literal: true

provides :netplan_config
unified_mode true

use '_partial/_config'

property :config, Hash, required: [:create]

default_action :create

action :create do
  netplan_install 'default' do
    action :install
    only_if { new_resource.install_package }
  end

  directory new_resource.config_dir do
    owner new_resource.owner
    group new_resource.group
    mode '0755'
    recursive true
  end

  validate_candidate(netplan_yaml(new_resource.config)) if new_resource.validate_config

  generation = pending_work('netplan generate', netplan_config_path, phase: :generate) if new_resource.validate_config
  pending = pending_apply if new_resource.apply
  work = generation || pending

  file netplan_config_path do
    sensitive new_resource.sensitive
    content netplan_yaml(new_resource.config)
    owner new_resource.owner
    group new_resource.group
    mode new_resource.mode
    notifies :create, "file[#{work.marker}]", :immediately if work
  end

  generate_config(generation, pending) if generation
  schedule_apply(pending) if pending
end

action :delete do
  validate_candidate(nil) if new_resource.validate_config

  generation = pending_work('netplan generate', netplan_config_path, phase: :generate) if new_resource.validate_config
  pending = pending_apply if new_resource.apply
  work = generation || pending

  file netplan_config_path do
    sensitive new_resource.sensitive
    action :delete
    notifies :create, "file[#{work.marker}]", :immediately if work
  end

  generate_config(generation, pending) if generation
  schedule_apply(pending) if pending
end

action_class do
  include NetplanCookbook::Helpers

  def pending_apply
    path = netplan_config_path unless new_resource.apply == :deferred
    pending_work(new_resource.apply_command, path)
  end

  def pending_work(command, path, phase: :apply)
    pending = NetplanCookbook::PendingApply.new(Chef::Config[:file_cache_path], command, path, phase: phase)
    file pending.marker do
      mode '0600'
      content 'pending'
      action :nothing
    end
    pending
  end

  def generate_config(generation, pending)
    ruby_block "netplan generate for #{netplan_config_path}" do
      block { generation.perform { shell_out!('netplan', 'generate', sensitive: new_resource.sensitive) } }
      only_if { generation.pending? }
      notifies :create, "file[#{pending.marker}]", :immediately if pending
    end
  end

  def schedule_apply(pending)
    command = new_resource.apply_command
    if new_resource.apply == :deferred
      # Register once in the parent run so nested resource collections
      # cannot flush the apply between related fragments.
      with_run_context :root do
        edit_resource(:ruby_block, "deferred apply #{pending.marker}") do
          block { pending.perform { shell_out!(command) } }
          only_if { pending.pending? }
          action :nothing
          delayed_action :run
        end
      end
    else
      ruby_block "netplan apply for #{netplan_config_path}" do
        block { pending.perform { shell_out!(command) } }
        only_if { pending.pending? }
      end
    end
  end

  def validate_candidate(content)
    path = netplan_config_path
    ruby_block "validate candidate for #{path}" do
      block do
        NetplanCookbook::Validation.stage(path, content) do |root|
          shell_out!('netplan', 'generate', '--root-dir', root, sensitive: new_resource.sensitive)
        end
      end
      only_if { (::File.exist?(path) ? ::File.read(path) : nil) != content }
    end
  end
end
