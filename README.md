# examination3-databasteknik-sys25d

This repository contains the code and documentation for the third examination in the course Databasteknik (SYS25D) at 
Medieinstitutet. The examination focuses on database design and implementation in PostgreSQL and MongoDB.

## Table of Contents
- [Introduction](#introduction)
- [Setup Instructions](#setup-instructions)
- [Database Design Choices](#database-design-choices)
- [Implementation](#implementation)
- [Analysis and Conclusion](#analysis-and-conclusion)

## Introduction
The database design was loosely based on a previous course's examination where we created a console chat application. 
The goal was to design a database schema that could efficiently store and retrieve messages, users, and chat rooms. 
The implementation involved creating tables, defining relationships, and implementing data access logic using SQL queries 
and ORM tools. We use PostgreSQL and MongoDB for the databases. Since it needs data integrity as well as something for
storing large amounts of data that is in a log format (like chat messages). The data of users, channels, permissions, and roles
are stored in PostgreSQL, and the messages are stored in MongoDB.

## Setup Instructions
> 1. Install Docker Desktop: https://www.docker.com/products/docker-desktop
 
> 2. Enter this command in the Docker terminal to start the containers: `docker run --name postgres-db -e POSTGRES_USER=<your-username> -e POSTGRES_PASSWORD=<your-password> -e POSTGRES_DB=chatdb -p 5432:5432 -v pgdata:/var/lib/postgresql/data -d postgres:17`

> 3. Enter this command in the Docker terminal to start the MongoDB container: `docker run -d --name mongodb -p 27017:27017 -e MONGO_INITDB_ROOT_USERNAME=<your-username> -e MONGO_INITDB_ROOT_PASSWORD=<your-password> -v mongodata:/data/db mongo:8`

> 4. Use a program like DataGrip to connect to the PostgreSQL database. https://www.jetbrains.com/help/datagrip/installation-guide.html

> 5. Use MongoDB Compass to connect to the MongoDB database. https://www.mongodb.com/try/download/compass

> 6. Clone the repository and open the project in DataGrip (or any other IDE that supports PostgreSQL) and click the plus
> sign and then Data Source -> PostgreSQL. Enter the username and password you used when starting the PostgreSQL container.
> Also name the Database chatdb. Then click Test Connection, and if everything works, click OK.

> 7. Now open the project in MongoDB Compass and click the plus sign. Click on Advanced Connection Options and go into
> the Authentication tab. Select Username/Password as the Authentication Method and Enter the username and password you used when starting the MongoDB container. 
> Then click Connect, which will test the connection. Then you can click Save & Connect.

> 8. Now go back to DataGrip and open up schema.sql and follow the instructions there. When the schema is created,
> you can run the seed.sql file to populate the database with some sample data. After that, you can test the queries in the 
> queries.sql file.

> 9. Now, open the mongo_setup_queries.js file and follow the instructions there.

> 10. Enjoy some coffee (or tea) and have fun!

## Database Design Choices

The main approach was to keep it simple yet robust and follow 3NF as much as possible:

### PostgreSQL

The main reason for using PostgreSQL was to ensure data integrity and support complex queries. 
The relational model is well-suited for managing structured data like users, roles, and permissions. 
It also provides ACID compliance, which is crucial for maintaining data consistency. 

Since this kind of data is also including a more sensitive nature (like personal information), it suits the SQL model 
well for data privacy and security. The schema design is optimized for performance and scalability, with indices and constraints 
in place to ensure data integrity and query efficiency (or at least good enough for my knowledge, I still have more to learn).

The main database tables are: app_user, channel, role, and permission.
These are connected with various junction tables, and other auxiliary sub-tables. 
The schema is also scalable if the user base grows to some extent.

### MongoDB

MongoDB is a document-oriented database well-suited for storing large amounts of data. 
It is good for storing data that is in a log format, like chat messages, that are basically logs. 
It is also good for handling semi-structured data and can be more flexible than SQL databases for certain use cases.

### PostGreSQL and MongoDB cooperation

Since MongoDB mainly stores messages and logs, you can use user_id and channel_id to connect it with PostgreSQL via C# and LINQ queries. 
This allows for efficient querying of user and channel information while leveraging MongoDB's flexibility for message storage.

## Implementation

### Schema Design

I choose to use Constraints after the table columns were defined, to be able to use more robust constraints instead
of declaring them in the column definitions. This made me able to use, for example, a Regex constraint on the username column.
This gives me more flexibility on the table design.

### ON DELETE Strategy

When designing the database schema, it is important to consider the ON DELETE strategy for foreign key relationships. 
For example, if a user is deleted, it might be necessary to cascade delete related records in other tables, 
such as messages or channel memberships. However, this should be done with caution, as it can lead to data loss if not handled properly.

**ON DELETE CASCADE** is a good choice for that purpose, as it ensures that related records are automatically deleted when a parent record is deleted, 
maintaining data consistency.

**ON DELETE SET NULL** is to good for making sure that related records are not deleted when a parent record is deleted.

**ON DELETE RESTRICT** is a good choice when you want to prevent the deletion of a parent record if there are related records in other tables.

## Analysis and Conclusion

### Performance and Tradeoffs

The database design is optimized for smaller scale chat applications, but it can be scaled up to support larger user bases.
PostgreSQL is strict and has a more rigid schema, which can be a tradeoff when it comes to flexibility. 
However, it provides strong data integrity and consistency, which is crucial for managing user data, permissions, and sensitive data.
Since it avoids duplicate data, it is very efficient in that regard, and the indexing makes it very fast to query data.

MongoDB is more flexible and can handle a huge amount of data, which messages and logs tend to be. 
However, it lacks the strong data integrity and consistency guarantees of SQL databases. Since that is not too important
for messages and logs, it is a good choice for storing them. The nature of logs is not fit for the relational model of SQL databases.
Which is why MongoDB and other NoSQL databases are better suited for that purpose.

### Duplication

In the PostgreSQL design, there is no duplication of data, as each table has a unique identifier and the relationships 
between tables are defined through foreign keys. This ensures that data is consistent and can be easily queried and updated.

In the MongoDB design, there can be duplicate data, as documents can be duplicated across collections. 
This can be managed through proper indexing and querying strategies. 

### Performance and Future Development

The low-scale model of this database design is lightweight and easy to use for a simple chat application.
It does have the foundations for upscaling if needed, but for a huge-scale application, more advanced techniques would be needed.
For future development, it would be important to consider the specific requirements of the application, 
such as the expected user base, data volume, and performance needs. This would help determine whether to stick with 
the current design or explore other options.

### Conclusion

In conclusion, the PostgreSQL design is a good choice for a simple chat application due to its strong data integrity and consistency, 
efficient querying, and lightweight nature. However, for larger scale applications, MongoDB and other NoSQL databases may be more suitable 
due to their flexibility and ability to handle large amounts of data. The choice between the two depends on the specific requirements 
of the application and the trade-offs between data integrity, performance, and scalability.