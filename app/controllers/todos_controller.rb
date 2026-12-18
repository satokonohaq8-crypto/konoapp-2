class TodosController < ApplicationController
  before_action :authenticate_user!
  before_action :set_goal
  before_action :set_todo, only: [:edit, :update, :toggle, :increment, :decrement, :check_today, :uncheck_today, :destroy]

  def create
    @todo = @goal.todos.build(todo_params)
    if @todo.save
      redirect_to goal_path(@goal), notice: "小目標を追加しました！"
    else
      alert_msg = if @todo.count_type? && @todo.target_count.to_i < 1
                    "カウント型の場合は「目標数（1以上）」を入力してください。"
                  elsif @todo.habit_type? && @todo.target_count.to_i < 1
                    "習慣・継続型の場合は「目標継続日数（1以上）」を入力してください。"
                  else
                    "小目標のタイトルと絵文字を入力してください。"
                  end
      redirect_to goal_path(@goal), alert: alert_msg
    end
  end

  def edit
  end

  def update
    if @todo.update(todo_params)
      if (@todo.count_type? || @todo.habit_type?) && @todo.target_count.present? && @todo.current_count >= @todo.target_count && !@todo.completed?
        @todo.update(completed: true)
      end
      redirect_to goal_path(@goal), notice: "小目標を更新しました！"
    else
      flash.now[:alert] = "入力内容を正しく確認してください。"
      render :edit, status: :unprocessable_entity
    end
  end

  # 完了 / 未完了の切り替え処理（完了時に実績ログへ自動連動）
  def toggle
    new_completed = !@todo.completed

    update_attrs = { completed: new_completed }
    if (@todo.count_type? || @todo.habit_type?) && @todo.target_count.present?
      if new_completed && @todo.current_count < @todo.target_count
        update_attrs[:current_count] = @todo.target_count
        update_attrs[:last_checked_on] = Date.current if @todo.habit_type?
      elsif !new_completed && @todo.current_count >= @todo.target_count
        update_attrs[:current_count] = [@todo.target_count - 1, 0].max
        update_attrs[:last_checked_on] = nil if @todo.habit_type?
      end
    end

    if @todo.update(update_attrs)
      if new_completed
        create_achievement_tweet!(@todo)
        redirect_to goal_path(@goal), notice: "「#{@todo.title}」を達成しました！実績ログにも自動記録されました 🎉", status: :see_other
      else
        redirect_to goal_path(@goal), status: :see_other
      end
    else
      redirect_to goal_path(@goal), alert: "状態の更新に失敗しました。", status: :see_other
    end
  end

  # カウントを +1 する処理
  def increment
    return redirect_to(goal_path(@goal), status: :see_other) unless @todo.count_type?

    new_count = @todo.current_count + 1
    reached_target = @todo.target_count.present? && new_count >= @todo.target_count
    was_completed = @todo.completed?

    if @todo.update(current_count: new_count, completed: (was_completed || reached_target))
      if !was_completed && reached_target
        create_achievement_tweet!(@todo)
        redirect_to goal_path(@goal), notice: "🎉「#{@todo.title}（#{@todo.target_count}#{@todo.display_unit}）」を達成しました！実績ログにも自動記録されました！", status: :see_other
      else
        redirect_to goal_path(@goal), notice: "「#{@todo.title}」を +1#{@todo.display_unit} 記録しました！（現在 #{new_count} / #{@todo.target_count}#{@todo.display_unit}）", status: :see_other
      end
    else
      redirect_to goal_path(@goal), alert: "カウントの更新に失敗しました。", status: :see_other
    end
  end

  # カウントを -1 戻す処理
  def decrement
    return redirect_to(goal_path(@goal), status: :see_other) unless @todo.count_type?

    new_count = [@todo.current_count - 1, 0].max
    still_completed = @todo.target_count.present? && new_count >= @todo.target_count

    @todo.update(current_count: new_count, completed: still_completed)
    redirect_to goal_path(@goal), status: :see_other
  end

  # 習慣・継続型：「今日達成！」を記録する処理
  def check_today
    return redirect_to(goal_path(@goal), status: :see_other) unless @todo.habit_type?
    return redirect_to(goal_path(@goal), status: :see_other) if @todo.checked_today?

    new_streak = (@todo.last_checked_on == Date.yesterday) ? (@todo.current_count + 1) : 1
    reached_target = @todo.target_count.present? && new_streak >= @todo.target_count
    was_completed = @todo.completed?

    if @todo.update(current_count: new_streak, last_checked_on: Date.current, completed: (was_completed || reached_target))
      if !was_completed && reached_target
        create_achievement_tweet!(@todo)
        redirect_to goal_path(@goal), notice: "🎉「#{@todo.title}（#{@todo.target_count}日連続）」を達成しました！実績ログにも自動記録されました！", status: :see_other
      else
        redirect_to goal_path(@goal), notice: "🔥「#{@todo.title}」連続 #{new_streak} 日目達成！（目標 #{@todo.target_count}日）", status: :see_other
      end
    else
      redirect_to goal_path(@goal), alert: "記録の更新に失敗しました。", status: :see_other
    end
  end

  # 習慣・継続型：本日のチェックを取り消す処理（押し間違い修正用）
  def uncheck_today
    return redirect_to(goal_path(@goal), status: :see_other) unless @todo.habit_type? && @todo.checked_today?

    restored_streak = [@todo.current_count - 1, 0].max
    restored_date = restored_streak > 0 ? Date.yesterday : nil
    still_completed = @todo.target_count.present? && restored_streak >= @todo.target_count

    @todo.update(current_count: restored_streak, last_checked_on: restored_date, completed: still_completed)
    redirect_to goal_path(@goal), status: :see_other
  end

  # 小目標の削除処理
  def destroy
    @todo.destroy
    redirect_to goal_path(@goal), notice: "小目標を削除しました。", status: :see_other
  end

  private

  def create_achievement_tweet!(todo)
    achievement_body = if todo.count_type? && todo.target_count.present?
                         "🎉 小目標「#{todo.title}（#{todo.target_count}#{todo.display_unit}）」を達成しました！"
                       elsif todo.habit_type? && todo.target_count.present?
                         "🎉 小目標「#{todo.title}（#{todo.target_count}日連続）」を達成しました！"
                       else
                         "🎉 小目標「#{todo.title}」を達成しました！"
                       end

    unless @goal.tweets.exists?(body: achievement_body)
      @goal.tweets.create(user: current_user, body: achievement_body)
    end
  end 
  def set_goal
    @goal = current_user.goals.find(params[:goal_id])
  end

  def set_todo
    @todo = @goal.todos.find(params[:id])
  end

  def todo_params
    params.require(:todo).permit(
      :title, :deadline, :priority, :priority_icon, :step, :memo,
      :todo_type, :target_count, :current_count, :unit, :estimated_minutes
    )
  end
end