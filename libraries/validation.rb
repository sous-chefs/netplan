# frozen_string_literal: true

require 'tmpdir'
require 'fileutils'

module NetplanCookbook
  module Validation
    # Preserve Netplan's precedence between vendor, persistent and runtime
    # layers. Overlay a custom directory onto the persistent layer.
    def self.stage(path, content, root: '/')
      Dir.mktmpdir('chef-netplan') do |stage|
        layers = %w(lib etc run).to_h { |layer| [::File.join(root, layer, 'netplan'), layer] }
        custom = ::File.dirname(path)
        layers.each do |source_dir, layer|
          destination = ::File.join(stage, layer, 'netplan')
          FileUtils.mkdir_p(destination)
          sources = [source_dir]
          sources << custom if layer == 'etc' && !layers.key?(custom)
          sources.each do |source|
            Dir.glob('*.yaml', base: source).each do |name|
              next if ::File.join(source, name) == path
              FileUtils.cp(::File.join(source, name), destination)
            end
          end
        end

        if content
          name = ::File.basename(path).sub(/\.yml\z/, '.yaml')
          ::File.write(::File.join(stage, layers.fetch(custom, 'etc'), 'netplan', name), content, perm: 0600)
        end
        yield stage
      end
    end
  end
end
