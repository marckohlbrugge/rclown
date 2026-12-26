require "open3"
require "timeout"

# Timeout alone doesn't end a program: Open3 waits for it to exit before the error gets out.
module Rclone::TimeLimit
  GRACE_PERIOD = 10.seconds

  extend self

  # Like Open3.capture3, but stops the program when the time is up.
  def capture3(*command, timeout:)
    Open3.popen3(*command) do |stdin, stdout, stderr, wait_thread|
      stdin.close

      enforce(timeout, wait_thread) do
        readers = [ stdout, stderr ].map { |io| Thread.new { io.read } }
        [ *readers.map(&:value), wait_thread.value ]
      end
    end
  end

  def enforce(timeout, wait_thread, &block)
    Timeout.timeout(timeout.to_i, &block)
  rescue Timeout::Error
    stop(wait_thread)
    raise
  end

  private
    def stop(wait_thread)
      Process.kill("TERM", wait_thread.pid)
      Process.kill("KILL", wait_thread.pid) unless wait_thread.join(GRACE_PERIOD)
    rescue Errno::ESRCH
      # It ended by itself in the meantime.
    end
end
