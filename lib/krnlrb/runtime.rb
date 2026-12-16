require "gutrb"

module KrnlRB
  ServiceDescriptor = Struct.new(:id, :version, :protocol, :capabilities, :metadata, keyword_init: true)

  class ServiceRegistry
    def initialize = (@services = {})
    def register(desc)
      GutRB::Semver.parse(desc.version)
      @services[desc.id] = desc
    end
    def get(id) = @services[id]
    def discover(capability = nil)
      items = @services.values
      capability ? items.select { |s| (s.capabilities || []).include?(capability) } : items
    end
    def unregister(id) = !@services.delete(id).nil?
  end

  class ServiceStateStore
    def initialize = (@state = {})
    def set(k, v) = (@state[k] = v)
    def get(k, default = nil) = @state.fetch(k, default)
    def delete(k) = !@state.delete(k).nil?
    def snapshot = @state.dup
  end

  class ServiceEventBus
    def initialize = (@handlers = Hash.new { |h, k| h[k] = [] })
    def on(topic, &block) = (@handlers[topic] << block; -> { @handlers[topic].delete(block) })
    def emit(topic, payload = nil) = (@handlers[topic].dup.each { |h| h.call(payload) }.length)
  end

  class MemoryTransport
    def initialize = (@channels = Hash.new { |h, k| h[k] = [] })
    def bind(channel, &block) = (@channels[channel] << block)
    def send_msg(channel, msg) = @channels[channel].map { |h| h.call(msg) }
  end

  class ProtocolResolver
    def initialize = (@handlers = {})
    def register(protocol, &block) = (@handlers[protocol] = block)
    def resolve(protocol) = @handlers.fetch(protocol) { raise GutRB::GutError.new("UNKNOWN_PROTOCOL", "Unknown protocol: #{protocol}") }
  end

  class LifecycleManager
    attr_reader :state
    def initialize(bus = nil) = (@state = :created; @bus = bus || ServiceEventBus.new)
    def transition(next_state) = (@state = next_state; @bus.emit("lifecycle.changed", next_state); @state)
  end

  class ServiceRuntime
    attr_reader :id, :registry, :state_store, :event_bus, :transport, :protocols, :lifecycle
    def initialize
      @id = GutRB.generate_id("krnl")
      @registry = ServiceRegistry.new; @state_store = ServiceStateStore.new
      @event_bus = ServiceEventBus.new; @transport = MemoryTransport.new
      @protocols = ProtocolResolver.new; @lifecycle = LifecycleManager.new(@event_bus)
    end
    def start = (@lifecycle.transition(:initializing); @lifecycle.transition(:running))
    def stop = (@lifecycle.transition(:stopping); @lifecycle.transition(:stopped))
  end
end
