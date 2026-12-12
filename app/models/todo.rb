class Todo < ApplicationRecord
  belongs_to :goal

  STEPS = {
    1 => "Step 1：準備・土台",
    2 => "Step 2：実践・積み上げ",
    3 => "Step 3：仕上げ・達成"
  }.freeze

  TODO_TYPES = {
    0 => "通常チェック型",
    1 => "カウント積み上げ型",
    2 => "習慣・継続型"
  }.freeze

  ESTIMATED_MINUTES_OPTIONS = [
    ["未設定", nil],
    ["約5分", 5],
    ["約15分", 15],
    ["約30分", 30],
    ["約1時間", 60],
    ["約2時間", 120]
  ].freeze

  after_initialize :set_default_priority_icon, if: :new_record?
  before_create :set_default_position

  scope :ordered, -> { order(Arel.sql("COALESCE(position, 999999) ASC, id ASC")) }

  validates :title, presence: true
  validates :priority, numericality: {
    only_integer: true,
    greater_than_or_equal_to: 1,
    less_than_or_equal_to: 5
  }
  validates :priority_icon, presence: true
  validates :step, inclusion: { in: STEPS.keys }
  validates :todo_type, inclusion: { in: TODO_TYPES.keys }
  validates :target_count, numericality: { only_integer: true, greater_than_or_equal_to: 1 }, if: -> { count_type? || habit_type? }
  validates :estimated_minutes, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  # カウント積み上げ型かどうか
  def count_type?
    todo_type == 1
  end

  # 習慣・継続型かどうか
  def habit_type?
    todo_type == 2
  end

  # 習慣型：本日すでに達成済みか
  def checked_today?
    habit_type? && last_checked_on == Date.current
  end

  # 👇 ここから追加
  # マイページ用：今日やるべき小目標かどうか
  def for_today?
    return false if completed?

    (habit_type? && !checked_today?) || (deadline.present? && deadline <= Date.current)
  end
  # 👆 ここまで追加

  # 習慣型：有効な現在の連続日数（2日以上空いた場合は0から再スタート）
  def effective_streak
    return 0 unless habit_type?
    return current_count if completed?
    return current_count if last_checked_on.present? && last_checked_on >= Date.yesterday

    0
  end

  # 習慣型の進捗率（0〜100%）
  def habit_progress_percentage
    return 0 unless habit_type? && target_count.to_i > 0

    [(effective_streak.to_f / target_count * 100).round, 100].min
  end

  # 表示用の単位（未入力時は「回」）
  def display_unit
    unit.presence || "回"
  end

  # カウント型の進捗率（0〜100%）
  def count_progress_percentage
    return 0 unless count_type? && target_count.to_i > 0

    [(current_count.to_f / target_count * 100).round, 100].min
  end

  # 所要時間の表示ラベル
  def estimated_duration_label
    return nil if estimated_minutes.blank?

    if estimated_minutes >= 60 && (estimated_minutes % 60).zero?
      "約#{estimated_minutes / 60}時間"
    else
      "約#{estimated_minutes}分"
    end
  end

  # ステップ名を返すメソッド
  def step_label
    STEPS[step] || STEPS[1]
  end

  # simple_calendar 表示用の日付定義
  def start_time
    deadline
  end

  private

  def set_default_priority_icon
    self.priority_icon = "🌱" if priority_icon.blank? || priority_icon == "⭐"
  end

  def set_default_position
    return if position.present? || goal.blank?

    max_pos = goal.todos.where(step: step).maximum(:position).to_i
    self.position = max_pos + 1
  end
end