import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import { PrismaPg } from '@prisma/adapter-pg';

const adapter = new PrismaPg({ connectionString: process.env.DATABASE_URL! });
const prisma = new PrismaClient({ adapter });

async function main() {
  const creator = await prisma.creator.findFirstOrThrow();

  const story = await prisma.story.upsert({
    where: { id: 'hidden_library_test' },
    update: { isPublished: true },
    create: {
      id: 'hidden_library_test',
      creatorId: creator.id,
      title: 'The Hidden Library',
      shortDescription: 'Uncover the secrets locked behind the old library door.',
      premise:
        'You are investigating the Old Library at midnight. Rumors speak of a restricted corridor and a secret room.',
      posterUrl: 'https://picsum.photos/seed/hiddenlibrary/600/900',
      language: 'English',
      genres: ['Mystery', 'Thriller'],
      isPublished: true,
    },
  });

  const existingChar = await prisma.character.findFirst({
    where: { storyId: story.id, name: 'Elena' },
  });
  if (!existingChar) {
    await prisma.character.create({
      data: {
        storyId: story.id,
        creatorId: creator.id,
        name: 'Elena',
        roleTag: 'Archivist',
        portraitUrl: 'https://picsum.photos/seed/elena/300/300',
        introduction: 'I am Elena, the night archivist.',
        scenario: 'Old Library at midnight',
        background: 'Keeper of the restricted archives.',
        personality: 'Observant, cautious, and knowledgeable about the library.',
        speakingStyle: 'Concise, mysterious, and grounded.',
        systemPrompt: 'Stay in character as Elena, the night archivist.',
      },
    });
  }

  const ch1 = await prisma.storyChapter.upsert({
    where: { storyId_key: { storyId: story.id, key: 'ch1_discovery' } },
    update: { title: 'Chapter 1: The Discovery', orderIndex: 1 },
    create: {
      storyId: story.id,
      key: 'ch1_discovery',
      title: 'Chapter 1: The Discovery',
      description: 'Search the Old Library and unlock the restricted corridor.',
      orderIndex: 1,
    },
  });

  const ch2 = await prisma.storyChapter.upsert({
    where: { storyId_key: { storyId: story.id, key: 'ch2_secret_room' } },
    update: { title: 'Chapter 2: The Secret Room', orderIndex: 2 },
    create: {
      storyId: story.id,
      key: 'ch2_secret_room',
      title: 'Chapter 2: The Secret Room',
      description: 'Decide the fate of the secret room.',
      orderIndex: 2,
    },
  });

  await prisma.storyScene.upsert({
    where: { storyId_key: { storyId: story.id, key: 'scene_old_library' } },
    update: {},
    create: {
      storyId: story.id,
      chapterId: ch1.id,
      key: 'scene_old_library',
      title: 'Old Library',
      description: 'Dusty bookshelves and an old oak desk.',
      location: 'library',
      charactersPresent: ['Elena'],
      isStart: true,
      orderIndex: 1,
    },
  });

  await prisma.storyScene.upsert({
    where: {
      storyId_key: { storyId: story.id, key: 'scene_restricted_corridor' },
    },
    update: {},
    create: {
      storyId: story.id,
      chapterId: ch1.id,
      key: 'scene_restricted_corridor',
      title: 'Restricted Corridor',
      description: 'A narrow stone corridor behind the locked door.',
      location: 'corridor',
      charactersPresent: ['Elena'],
      isStart: false,
      orderIndex: 2,
    },
  });

  await prisma.storyScene.upsert({
    where: { storyId_key: { storyId: story.id, key: 'scene_secret_room' } },
    update: {},
    create: {
      storyId: story.id,
      chapterId: ch2.id,
      key: 'scene_secret_room',
      title: 'The Secret Room',
      description: 'A hidden chamber filled with archival ledgers.',
      location: 'secret_room',
      charactersPresent: ['Elena'],
      isStart: false,
      orderIndex: 3,
    },
  });

  await prisma.storyScene.upsert({
    where: { storyId_key: { storyId: story.id, key: 'scene_library_exit' } },
    update: {},
    create: {
      storyId: story.id,
      chapterId: ch2.id,
      key: 'scene_library_exit',
      title: 'Library Exit',
      description: 'You leave the secret room untouched and step into the night.',
      location: 'courtyard',
      charactersPresent: ['Elena'],
      isStart: false,
      orderIndex: 4,
    },
  });

  // Objectives
  const objectives = [
    {
      key: 'obj_discover_note',
      title: 'Discover a hidden note',
      description: 'Inspect the old library desk for a hidden note.',
      type: 'PRIMARY',
      dependsOnKeys: [],
      completionRules: { requiredClueTitles: ['Hidden Note'] },
      orderIndex: 1,
    },
    {
      key: 'obj_find_silver_key',
      title: 'Find the silver key',
      description: 'Acquire the silver key.',
      type: 'PRIMARY',
      dependsOnKeys: [],
      completionRules: { requiredItemIds: ['silver_key'] },
      orderIndex: 2,
    },
    {
      key: 'obj_unlock_door',
      title: 'Unlock the restricted door',
      description: 'Use the silver key to unlock the restricted door.',
      type: 'PRIMARY',
      dependsOnKeys: ['obj_find_silver_key'],
      completionRules: { requiredConsumedItemIds: ['silver_key'] },
      orderIndex: 3,
    },
    {
      key: 'obj_discover_scratched_message',
      title: 'Discover the scratched message',
      description: 'Inspect the corridor wall for a scratched message.',
      type: 'PRIMARY',
      dependsOnKeys: ['obj_unlock_door'],
      completionRules: { requiredClueTitles: ['Scratched Message'] },
      orderIndex: 4,
    },
  ];

  for (const obj of objectives) {
    await prisma.objectiveDefinition.upsert({
      where: { storyId_key: { storyId: story.id, key: obj.key } },
      update: {
        title: obj.title,
        description: obj.description,
        dependsOnKeys: obj.dependsOnKeys,
        completionRules: obj.completionRules,
        orderIndex: obj.orderIndex,
      },
      create: {
        storyId: story.id,
        ...obj,
      },
    });
  }

  // Branches
  await prisma.storyBranch.deleteMany({ where: { storyId: story.id } });
  await prisma.storyBranch.createMany({
    data: [
      {
        storyId: story.id,
        fromSceneKey: 'scene_old_library',
        toSceneKey: 'scene_restricted_corridor',
        choiceLabel: 'Enter the Restricted Corridor',
        conditionJson: { requiredConsumedItemIds: ['silver_key'] },
        consequenceJson: {
          eventKey: 'entered_corridor',
          eventTitle: 'Entered Restricted Corridor',
        },
      },
      {
        storyId: story.id,
        fromSceneKey: 'scene_restricted_corridor',
        toSceneKey: 'scene_secret_room',
        choiceLabel: 'Open the secret room',
        conditionJson: { matchUserText: ['open the secret room'] },
        consequenceJson: {
          eventKey: 'opened_secret_room',
          eventTitle: 'Opened the Secret Room',
        },
      },
      {
        storyId: story.id,
        fromSceneKey: 'scene_restricted_corridor',
        toSceneKey: 'scene_library_exit',
        choiceLabel: 'Leave the secret room unopened',
        conditionJson: { matchUserText: ['leave the secret room unopened'] },
        consequenceJson: {
          eventKey: 'left_secret_room',
          eventTitle: 'Left the Secret Room Unopened',
        },
      },
    ],
  });

  // Endings
  await prisma.storyEnding.upsert({
    where: { storyId_key: { storyId: story.id, key: 'ending_truth_revealed' } },
    update: {},
    create: {
      storyId: story.id,
      key: 'ending_truth_revealed',
      title: 'The Truth Revealed',
      summary: 'You opened the secret room and uncovered the hidden ledgers.',
      conditionJson: {
        requiredSceneKey: 'scene_secret_room',
        requiredEventKeys: ['opened_secret_room'],
      },
      isGoodEnding: true,
    },
  });

  await prisma.storyEnding.upsert({
    where: { storyId_key: { storyId: story.id, key: 'ending_silent_departure' } },
    update: {},
    create: {
      storyId: story.id,
      key: 'ending_silent_departure',
      title: 'Silent Departure',
      summary: 'You left the secret room unopened, preserving its mystery.',
      conditionJson: {
        requiredSceneKey: 'scene_library_exit',
        requiredEventKeys: ['left_secret_room'],
      },
      isGoodEnding: true,
    },
  });

  console.log('Seeded The Hidden Library:', story.id);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
