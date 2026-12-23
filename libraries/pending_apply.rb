# frozen_string_literal: true

require 'digest'

module NetplanCookbook
  class PendingApply
    attr_reader :marker

    def initialize(cache, command, path = nil)
      key = Digest::SHA256.hexdigest([command, path].join("\0"))
      @marker = ::File.join(cache, "netplan-#{key}.pending")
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
