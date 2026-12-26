module Assistant
  # What the assistant knows: the help guides (help_guides in es.yml), no
  # business data and no search engine (Fernando, 2026-12-02: «sin RAG»).
  #
  # - The index: one line per guide (its key, title and summary), the same
  #   for every question, so the API caches it.
  # - The guide of the screen the user is on, whole, with each question.
  # - Any other guide, whole, when the model asks for it by key (read_guide).
  #
  # Only the guides of what the user can open: the submodules of a
  # development quoted apart that is off are left out (PaidFeature).
  class Knowledge
    SCREENS = "screens".freeze
    PROCESSES = "processes".freeze
    MANUAL = "manual".freeze

    def initialize(user)
      @user = user
    end

    # key => guide content (a hash with title, summary, steps, tips, effects).
    def guides
      @guides ||= begin
        all = I18n.t("help_guides", locale: :es)
        found = {}
        collect(all[:screens], SCREENS, found)
        all[:processes].each { |name, content| found["#{PROCESSES}.#{name}"] = content }
        # The manual's tasks, with their examples.
        ManualTask.all.each { |task| found["#{MANUAL}.#{task.key}"] = task.as_guide }
        found.reject { |key, _| hidden?(key) }
      end
    end

    def index
      guides.map { |key, content| "- #{key}: #{content[:title]}. #{content[:summary]}" }.join("\n")
    end

    def exists?(key) = guides.key?(key.to_s)

    # The guide as plain text, or nil when there is none by that key.
    def guide(key)
      content = guides[key.to_s] or return nil

      lines = [ "# #{content[:title]} (#{key})", content[:summary].to_s ]
      { steps: "Pasos", formulas: "Cómo se calcula", tips: "Consejos", effects: "Qué más cambia en el sistema" }.each do |part, heading|
        items = Array(content[part])
        next if items.empty?

        lines << "#{heading}:"
        lines.concat(items.map { "- #{it}" })
      end
      lines.join("\n")
    end

    # The guide key of a page ("screens.trading.purchases.index"), when it has one.
    def self.screen_key(controller_path, action_name)
      HelpGuide.screen_key(controller_path, action_name).delete_prefix("help_guides.")
    end

    private
      # A node with a title is a guide; anything else groups more of them.
      def collect(node, prefix, found)
        node.each do |name, content|
          next unless content.is_a?(Hash)

          key = "#{prefix}.#{name}"
          content.key?(:title) ? found[key] = content : collect(content, key, found)
        end
      end

      def hidden?(key)
        return false unless key.start_with?("#{SCREENS}.")
        return false if @user.data_exporter?

        # The completion contract is between user 1 and whoever signs it.
        return true if key.include?("completion_contracts")

        locked.any? { key.start_with?("#{SCREENS}.#{it}.") }
      end

      def locked = @locked ||= PaidFeature.locked_submodules
  end
end
