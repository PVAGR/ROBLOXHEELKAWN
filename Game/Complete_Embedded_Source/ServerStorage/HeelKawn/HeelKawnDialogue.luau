-- HeelKawnDialogue: Contextual NPC dialogue generation
-- Generates speech lines based on NPC state (needs, task, relationships, alignment)

local HeelKawnDialogue = {}

local HUNGER_LINES = {
	"I need to find food...",
	"My stomach won't stop growling.",
	"Haven't eaten in a while...",
	"Could use some berries right about now.",
	"Hunger gnaws at me.",
}

local COLD_LINES = {
	"It's getting cold...",
	"Wish I was by the hearth.",
	"The chill cuts deep today.",
	"I should warm up soon.",
	"This cold is bone-deep.",
}

local TIRED_LINES = {
	"I'm exhausted...",
	"Need to rest soon.",
	"My arms ache from work.",
	"Can't keep going much longer.",
	"Everything feels heavy.",
}

local FORAGE_LINES = {
	"These berries look ripe.",
	"Found a good bush today.",
	"Nature provides, if you know where to look.",
	"The bushes are yielding well this season.",
}

local CHOP_LINES = {
	"This wood will serve us well.",
	"Timber!",
	"One more log for the pile.",
	"The forest gives, and we give back.",
	"Good, straight grain on this one.",
}

local BUILD_LINES = {
	"The shelter is coming along nicely.",
	"We need more wood for the next structure.",
	"Good progress today.",
	"Building for the future, one log at a time.",
	"This will stand for generations.",
}

local MINE_LINES = {
	"Stone for the community.",
	"The earth gives slowly, but it gives.",
	"My pick strikes true today.",
	"Good stone here, solid and strong.",
}

local DELIVER_LINES = {
	"Bringing this back for everyone.",
	"For the stockpile.",
	"Community first, always.",
	"This will help us all.",
}

local TRADE_LINES = {
	"Fair trade benefits both sides.",
	"Let's make a deal.",
	"The market is busy today.",
	"Good for you, good for me.",
}

local GUARD_LINES = {
	"I'll keep watch.",
	"All seems quiet... for now.",
	"Eyes on the horizon.",
	"The community rests while I guard.",
}

local PLANT_LINES = {
	"Seeds in the ground, hope in the heart.",
	"Planting for the future.",
	"Each seed is a promise.",
}

local HARVEST_LINES = {
	"Harvest time! The labor pays off.",
	"Good yield this season.",
	"The land has been generous.",
}

local GREETING_LINES = {
	"Hello there.",
	"Good to see you.",
	"How are things?",
	"Another day in our world.",
	"Fine weather for working.",
}

local FRIEND_LINES = {
	"My friend! Good to see you.",
	"We've shared much, you and I.",
	"Always a pleasure.",
	"Your company lightens the work.",
	"We've been through a lot together.",
}

local PARTNER_LINES = {
	"My love, you make this life better.",
	"Together, as always.",
	"I'm glad you're by my side.",
	"You are my home.",
	"The world is better with you in it.",
}

local CLAN_LINES = {
	"For the clan!",
	"Our people are strong.",
	"Clan matters come first.",
	"We stand together.",
}

local HIGH_ASHA_LINES = {
	"The world feels right when we work together.",
	"Order brings peace to the land.",
	"Truth is the path forward.",
	"I feel the harmony growing.",
	"When we give, we receive more than we know.",
}

local LOW_ASHA_LINES = {
	"Something is wrong... I feel it.",
	"The land suffers, and so do we.",
	"There is unease in the air.",
	"I sense disorder creeping in.",
	"We must do better, all of us.",
}

local CHILD_LINES = {
	"When I grow up, I'll be a great builder!",
	"The world is so big and full of wonder...",
	"I want to help too!",
	"Someday I'll lead the clan.",
	"Is it time to eat yet?",
}

local ELDER_LINES = {
	"In my day, we built with far less.",
	"Wisdom comes with years, young one.",
	"I've seen much in my time on this earth.",
	"The young don't know how good they have it.",
	"Listen well, for the old have much to teach.",
}

local STARVING_LINES = {
	"I haven't eaten in so long...",
	"Hunger consumes my every thought.",
	"I don't know how much longer I can go on.",
	"Please... if anyone has food to spare...",
}

local SICK_LINES = {
	"I don't feel well at all...",
	"This illness weighs heavy on me.",
	"I should rest, but there's work to do.",
	"I hope this passes soon.",
}

local PHILOSOPHY_LINES = {
	"What is our purpose here, I wonder?",
	"The land remembers what we do to it.",
	"Every action ripples outward, touching others.",
	"We are stewards, not owners, of this world.",
	"Trust is earned slowly, and lost quickly.",
	"The path of Asha is not the easy path, but it is the right one.",
	"In the end, what we build for others matters most.",
	"Even the smallest good deed shifts the balance.",
	"To live well is to live for more than oneself.",
	"The struggle between order and chaos is in every choice we make.",
}

local TEAMWORK_LINES = {
	"Let's work on this together!",
	"Many hands make light work.",
	"I'll help you with that.",
	"Together we can do more.",
	"Good to have a partner for this task.",
}

local SETTLEMENT_LINES = {
	"We should build our own home, away from here.",
	"It's time we founded our own settlement.",
	"Our clan needs room to grow.",
	"Let us find new land and make it our own.",
	"The old settlement is crowded. We should branch out.",
}

local function pick(lines)
	return lines[math.random(1, #lines)]
end

local function isCritical(need)
	return need < 0.25
end

function HeelKawnDialogue.generate(person, context)
	context = context or "idle"

	if person.starving then
		return pick(STARVING_LINES)
	end

	if person.diseaseTicks and person.diseaseTicks > 0 then
		if math.random() < 0.5 then
			return pick(SICK_LINES)
		end
	end

	if context == "need" or (context == "social" and math.random() < 0.3) then
		if isCritical(person.needs.hunger) then
			return pick(HUNGER_LINES)
		end
		if isCritical(person.needs.warmth) then
			return pick(COLD_LINES)
		end
		if isCritical(person.needs.energy) then
			return pick(TIRED_LINES)
		end
	end

	if person.isChild and math.random() < 0.4 then
		return pick(CHILD_LINES)
	end

	if person.isElder and math.random() < 0.3 then
		return pick(ELDER_LINES)
	end

	if context == "work" and person.task then
		local taskType = person.task.type
		if taskType == "forage" then return pick(FORAGE_LINES)
		elseif taskType == "chop" then return pick(CHOP_LINES)
		elseif taskType == "build" then return pick(BUILD_LINES)
		elseif taskType == "mine" then return pick(MINE_LINES)
		elseif taskType == "deliver" then return pick(DELIVER_LINES)
		elseif taskType == "trade" then return pick(TRADE_LINES)
		elseif taskType == "guard" then return pick(GUARD_LINES)
		elseif taskType == "plant" then return pick(PLANT_LINES)
		elseif taskType == "harvest" then return pick(HARVEST_LINES)
		end
	end

	if context == "social" then
		if math.random() < 0.08 then
			return pick(PHILOSOPHY_LINES)
		end
		if person.alignment > 30 and math.random() < 0.2 then
			return pick(HIGH_ASHA_LINES)
		elseif person.alignment < -20 and math.random() < 0.2 then
			return pick(LOW_ASHA_LINES)
		end

		return pick(GREETING_LINES)
	end
	if context == "idle" then
		if math.random() < 0.05 then
			return pick(PHILOSOPHY_LINES)
		end
		if person.alignment > 40 and math.random() < 0.15 then
			return pick(HIGH_ASHA_LINES)
		end
		if person.alignment < -20 and math.random() < 0.15 then
			return pick(LOW_ASHA_LINES)
		end
	end

	if context == "teamwork" then
		return pick(TEAMWORK_LINES)
	end
	if context == "settlement" then
		return pick(SETTLEMENT_LINES)
	end
	return pick(GREETING_LINES)
end

function HeelKawnDialogue.socialLine(person, other)
	local rel = person:relationshipFor(other)
	if rel then
		if rel.kind == "partner" then
			return pick(PARTNER_LINES)
		elseif rel.kind == "friend" then
			return pick(FRIEND_LINES)
		end
	end

	if person.clan and other.clan and person.clan == other.clan and math.random() < 0.3 then
		return pick(CLAN_LINES)
	end

	return HeelKawnDialogue.generate(person, "social")
end

return HeelKawnDialogue