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

  test "disk sizes are in the same units as memory" do
    health = SystemHealth.new
    df = <<~DF
      Filesystem     1024-blocks      Used Available Capacity Mounted on
      overlay          354418688 271581184  68463616      80% /
    DF

    usage = health.stub(:`, ->(command) { command.start_with?("df") ? df : "" }) { health.disk_usage }

    assert_equal({ used: "259.0 GB", total: "338.0 GB", percentage: 80 }, usage)
  end

  test "disks of a terabyte or more are shown in TB" do
    health = SystemHealth.new
    df = <<~DF
      Filesystem 1024-blocks     Used  Available Capacity Mounted on
      /dev/disk3  3902749112 13421772 3889327340       1% /
    DF

    usage = health.stub(:`, ->(command) { command.start_with?("df") ? df : "" }) { health.disk_usage }

    assert_equal "3.6 TB", usage[:total]
  end
end
