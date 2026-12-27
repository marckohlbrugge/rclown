require "test_helper"

class SystemHealthTest < ActiveSupport::TestCase
  MEMINFO = <<~MEMINFO
    MemTotal:       64291104 kB
    MemFree:         1203456 kB
    MemAvailable:   31575016 kB
    Buffers:          812345 kB
  MEMINFO

  test "memory on Linux is read from /proc/meminfo, without the free command" do
    health = SystemHealth.new

    usage = health.stub(:macos?, false) do
      File.stub(:read, ->(path) { path == "/proc/meminfo" ? MEMINFO : raise(Errno::ENOENT) }) { health.memory_usage }
    end

    assert_equal({ used: "31.2 GB", total: "61.3 GB", percentage: 50.9 }, usage)
  end

  test "memory is unknown when /proc/meminfo can't be read" do
    health = SystemHealth.new

    usage = health.stub(:macos?, false) do
      File.stub(:read, ->(_path) { raise Errno::ENOENT }) { health.memory_usage }
    end

    assert_nil usage
  end
end
