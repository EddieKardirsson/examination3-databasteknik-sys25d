// MongoDB commands to set up the database, collections, indexes, and sample queries

// Open MongoDB Compass and connect to your local or remote MongoDB instance (which you set up with Docker or other means).
// Inside MongoDB Compass open MongoDB Shell and run the following commands, copy-paste them one by one.

// List existing databases, if it is first time, the chatdb won't be listed.
show dbs

// Switch/Create database and use it (and name it automatically if created)
use chatdb

// Setup schema: messages
db.createCollection("messages", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [ "channel_id", "user_id", "sent_at", "text" ],
      properties: {
        channel_id: {   // main identifier for channel
          bsonType: "int",
          description: "'channel_id' must be an integer and is required"
        },
        user_id: {      // identifier for user who sent the message
          bsonType: "int",
          description: "'user_id' must be an integer and is required"
        },
        sent_at: {
          bsonType: "date",
          description: "'sent_at' must be a date and is required"
        },
        text: {
          bsonType: "string",
          description: "'text' must be a string and is required"
        }
      }
    }
  }
})

// Setup schema: moderation_events
db.createCollection("moderation_events", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: [ "channel_id", "actor_user_id", "type", "created_at", "reason" ],
      properties: {
        channel_id: {   // main identifier for channel
          bsonType: "int",
          description: "'channel_id' must be an integer and is required"
        },
        actor_user_id: {    // identifier for the higher privilege user who performed the action
          bsonType: "int",
          description: "'actor_user_id' must be an integer and is required"
        },
        type: {
          bsonType: "string",
          description: "'type' must be a string and is required"
        },
        created_at: {
          bsonType: "date",
          description: "'created_at' must be a date and is required"
        },
        reason: {
          bsonType: "string",
          description: "'reason' must be a string and is required"
        }
      }
    }
  }
})

// IMPORTANT: Open the collection in MongoDB Compass and press Import or Add Data button,
// then select the JSON file to import sample data into the collections.
// First open messages collection and import messages.json
// Then open moderation_events collection and import moderation_events.json
// This is the easiest way to load data into MongoDB. In my humble opinion.

// Create Indexes
db.messages.createIndex({ channel_id: 1, sent_at: 1 }) // For querying messages by channel and sorting by sent_at
db.messages.createIndex({ channel_id: 1, sent_at: -1 }) // For querying messages by channel and sorting by sent_at descending
db.messages.createIndex({ user_id: 1}); // For querying messages by user_id

db.moderation_events.createIndex({ channel_id: 1, created_at: -1 })    // For querying moderation events by channel and sorting by created_at descending
db.moderation_events.createIndex({ actor_user_id: 1}) // Querying events by actor_user_id
db.moderation_events.createIndex({ type: 1 })  // For filtering by type if needed

// NOTE: Now the database is set up with collection, schema, sample data and indices and ready for queries.

// Queries
// Latest messages in a channel, limit to 10
db.messages
  .find({ channel_id: 1 })
  .sort({ sent_at: -1 })
  .limit(10)

// Moderation events in a channel, newest first
db.moderation_events
  .find({ channel_id: 1 })
  .sort({ created_at: -1 })
  .limit(20)

// Find all events performed by a specific actor_user_id
db.moderation_events
  .find({ actor_user_id: 4 })
  .sort({ created_at: -1 })
