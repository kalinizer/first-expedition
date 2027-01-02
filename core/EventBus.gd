extends Node
## Autoload. The simulation announces; the screens listen. The simulation never calls a screen.

@warning_ignore_start("unused_signal")
signal hero_summoned(hero: HeroData)
signal hero_died(hero: HeroData, floor_num: int, killer_name: String)
signal skill_fused(hero: HeroData, fused_skill_name: String)
signal skill_leveled(hero: HeroData, skill_name: String, level: int)
signal engraving_awakened(hero: HeroData, engraving_name: String)
signal order_refused(hero: HeroData, reason_tag: String)
signal order_taken()               # an order of the Master's in the Tower that somebody acts on
signal promotion_completed(hero: HeroData, success: bool, new_star_rank: int)
signal collapse_clock_expired(dimension_id: int)
signal lobby_note(text: String, tone: String)
signal speed_changed(speed: int, why: String)
signal day_started(day: int)
signal film_asked(lost: Dictionary)  # somebody wants to see a dead one's life, see LifeFilm
signal rewatch_asked()             # somebody wants to see the last fight again
signal state_changed()
@warning_ignore_restore("unused_signal")
