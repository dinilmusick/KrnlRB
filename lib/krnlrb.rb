# frozen_string_literal: true

require "gutrb"

module KrnlRB
  VERSION = "0.1.0"

  class KernelRegistry
    def initialize
      @intents = {}
    end

    def register(name, &handler)
      GutRB.invariant(!name.to_s.strip.empty?, "Intent name is required")
      GutRB.invariant(block_given?, "Intent handler block is required")
      @intents[name.to_sym] = handler
      self
    end

    def dispatch(name, payload = {})
      handler = @intents[name.to_sym]
      raise KeyError, "Unknown intent: #{name}" unless handler

      handler.call(payload)
    end

    def registered_intents
      @intents.keys
    end
  end
end
