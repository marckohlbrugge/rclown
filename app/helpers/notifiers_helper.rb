module NotifiersHelper
  def notifier_events(notifier)
    events = [ ("failure" if notifier.notify_on_failure?), ("success" if notifier.notify_on_success?) ].compact
    events.any? ? events.to_sentence.capitalize : tag.span("Nothing", class: "text-faint")
  end

  # Its last delivery failed, and nothing got through since.
  def notifier_failing?(notifier)
    notifier.last_failed_at.present? && (notifier.last_notified_at.nil? || notifier.last_failed_at > notifier.last_notified_at)
  end
end
