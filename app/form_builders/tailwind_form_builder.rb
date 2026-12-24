class TailwindFormBuilder < ActionView::Helpers::FormBuilder
  %w[text_field url_field email_field number_field password_field telephone_field text_area].each do |method_name|
    define_method(method_name) do |attribute, options = {}|
      options[:class] = merge_classes("field", options[:class])
      super(attribute, options)
    end
  end

  def label(attribute, text = nil, options = {}, &block)
    text, options = nil, text if text.is_a?(Hash)
    options[:class] ||= "block text-base font-medium text-ink sm:text-sm"
    super(attribute, text, options, &block)
  end

  def select(attribute, choices = nil, options = {}, html_options = {}, &block)
    html_options[:class] = merge_classes(SELECT_CLASSES, html_options[:class])
    with_chevron super(attribute, choices, options, html_options, &block)
  end

  def collection_select(attribute, collection, value_method, text_method, options = {}, html_options = {})
    html_options[:class] = merge_classes(SELECT_CLASSES, html_options[:class])
    with_chevron super(attribute, collection, value_method, text_method, options, html_options)
  end

  def check_box(attribute, options = {}, checked_value = "1", unchecked_value = "0")
    options[:class] = merge_classes(CHOICE_CLASSES, "rounded-sm", options[:class])
    super(attribute, options, checked_value, unchecked_value)
  end

  def radio_button(attribute, tag_value, options = {})
    options[:class] = merge_classes(CHOICE_CLASSES, options[:class])
    super(attribute, tag_value, options)
  end

  def hint(text)
    @template.tag.p text, class: "text-base text-muted text-pretty sm:text-sm"
  end

  # A control under its label, with an optional hint below.
  def group(attribute, text = nil, hint: nil, &block)
    @template.tag.div class: "flex flex-col gap-1.5" do
      @template.safe_join [ label(attribute, text), @template.capture(&block), (self.hint(hint) if hint) ]
    end
  end

  # A group of related choices, with its question as the legend.
  def choices(legend, &block)
    @template.tag.fieldset class: "flex flex-col gap-2" do
      @template.tag.legend(legend, class: "text-base font-medium text-ink sm:text-sm") +
        @template.tag.div(class: "flex flex-col gap-2 pt-2", &block)
    end
  end

  # A radio or checkbox with its label, and what choosing it means.
  def choice(control, title, description = nil)
    @template.tag.label class: "flex items-start gap-2.5 text-base sm:text-sm" do
      @template.tag.span(control, class: "flex h-lh shrink-0 items-center") +
        @template.tag.span(class: "flex flex-col") do
          @template.safe_join [ @template.tag.span(title, class: "text-ink"), (@template.tag.span(description, class: "text-muted text-pretty") if description) ]
        end
    end
  end

  private
    # The native picker, with our own chevron: WebKit ignores height and ring on a native-looking select.
    SELECT_CLASSES = "field col-span-full row-start-1 appearance-none pr-8"
    CHOICE_CLASSES = "size-5 shrink-0 accent-primary focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-500 sm:size-4"

    def with_chevron(select)
      @template.tag.span class: "grid grid-cols-[1fr_--spacing(8)]" do
        select + @template.icon("chevron-up-down", "fill-muted pointer-events-none col-start-2 row-start-1 place-self-center")
      end
    end

    def merge_classes(*classes)
      classes.compact.join(" ")
    end
end
