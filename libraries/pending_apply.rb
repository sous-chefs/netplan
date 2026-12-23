# frozen_string_literal: true

require 'digest'

module NetplanCookbook
  class PendingApply
    attr_reader :marker

    def initialize(cache, command, path = nil, phase: :apply)
      key = Digest::SHA256.hexdigest([command, path].join("\0"))
      prefix = phase == :generate ? 'netplan-generate' : 'netplan'
      @marker = ::File.join(cache, "#{prefix}-#{key}.pending")
    end

    def pending?
      ::File.exist?(marker)
    end

    def perform
      return unless pending?
      yield
      ::File.delete(marker)
    end
  end
end
