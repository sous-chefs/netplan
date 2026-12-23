# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/pending_apply'

describe NetplanCookbook::PendingApply do
  it 'keeps failed work for the next converge and clears it only on success' do
    Dir.mktmpdir do |cache|
      pending = described_class.new(cache, 'test-only', '/etc/netplan/eth0.yaml')
      File.write(pending.marker, 'pending')
      expect { pending.perform { raise 'apply failed' } }.to raise_error('apply failed')
      retry_apply = described_class.new(cache, 'test-only', '/etc/netplan/eth0.yaml')
      expect { |block| retry_apply.perform(&block) }.to yield_control.once
      expect { |block| retry_apply.perform(&block) }.not_to yield_control
    end
  end

  it 'applies once per command for a deferred group' do
    Dir.mktmpdir do |cache|
      batch = Array.new(3) { described_class.new(cache, 'test-only') }
      batch.each { |work| File.write(work.marker, 'pending') }
      calls = []
      batch.each { |work| work.perform { calls << work.marker } }
      expect(calls).to eq([batch.first.marker])
      expect(described_class.new(cache, 'other').marker).not_to eq(batch.first.marker)
    end
  end
end
