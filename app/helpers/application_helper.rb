module ApplicationHelper
  AVATAR_PALETTE = ["#5B87B5", "#479A92", "#659B6E", "#D4A13B", "#DC7F57", "#C96E82", "#8473B8", "#8C766A"].freeze

  AVATAR_PRESET_META = {
    "cat"     => { file: "avatars/cat.png",     label: "ねこ",     bg: "#EBF1F6" },
    "dog"     => { file: "avatars/dog.png",     label: "いぬ",     bg: "#F9EFEA" },
    "rabbit"  => { file: "avatars/rabbit.png",  label: "うさぎ",   bg: "#FBEFF2" },
    "bear"    => { file: "avatars/bear.png",    label: "くま",     bg: "#F2EFF8" },
    "bard"    => { file: "avatars/bard.png",    label: "とり",     bg: "#EBF5EE" },
    "fox"     => { file: "avatars/fox.png",     label: "きつね",   bg: "#FDF5E6" },
    "penguin" => { file: "avatars/penguin.png", label: "ペンギン", bg: "#EDF2F7" },
    "horse"   => { file: "avatars/horse.png",   label: "うま",     bg: "#EEF5EF" },
    "shika"   => { file: "avatars/shika.png",   label: "しか",     bg: "#F2EFF9" },
    "syake"   => { file: "avatars/syake.png",   label: "しゃけ",   bg: "#FDEEE9" }
  }.freeze

  def display_name_for(user)
    return "ゲスト" if user.nil?
    user.try(:name).presence || user.email.to_s.split("@").first
  end

  def avatar_color_for(user)
    return AVATAR_PALETTE.first if user.nil?
    if !user.avatar.attached? && user.try(:avatar_preset).present? && AVATAR_PRESET_META.key?(user.avatar_preset)
      return AVATAR_PRESET_META[user.avatar_preset][:bg]
    end
    return AVATAR_PALETTE.first if user.id.nil?
    AVATAR_PALETTE[user.id % AVATAR_PALETTE.size]
  end

  # アバターの中身（アップロード画像 / プリセット画像 / イニシャル）を自動出力
  def user_avatar_content(user)
    if user&.avatar&.attached? && user.avatar.persisted?
      image_tag user.avatar, alt: display_name_for(user), class: "user-avatar-img"
    elsif user&.try(:avatar_preset).present? && AVATAR_PRESET_META.key?(user.avatar_preset)
      preset_avatar_image(user.avatar_preset)
    else
      initial = display_name_for(user).strip[0]&.upcase || "?"
      content_tag(:span, initial)
    end
  end

  def preset_avatar_image(key)
    meta = AVATAR_PRESET_META[key.to_s]
    return "" unless meta
    image_tag meta[:file], alt: meta[:label], class: "user-avatar-img"
  end
end