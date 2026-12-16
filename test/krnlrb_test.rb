require "minitest/autorun"
require "krnlrb"
class KrnlRBTest < Minitest::Test
  def test_runtime
    rt = KrnlRB::ServiceRuntime.new
    events = []
    rt.event_bus.on("lifecycle.changed") { |s| events << s }
    rt.start
    assert_equal :running, rt.lifecycle.state
    assert_equal [:initializing, :running], events
    d = KrnlRB::ServiceDescriptor.new(id: "auth", version: "1.0.0", protocol: "mem", capabilities: ["oauth"])
    rt.registry.register(d)
    assert_equal 1, rt.registry.discover("oauth").length
    rt.transport.bind("ping") { |m| { pong: m } }
    assert_equal [{ pong: 42 }], rt.transport.send_msg("ping", 42)
    assert_raises(GutRB::GutError) { rt.protocols.resolve("missing") }
    rt.stop
    assert_equal :stopped, rt.lifecycle.state
  end
end
