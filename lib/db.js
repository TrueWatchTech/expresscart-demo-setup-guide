const MongoClient = require('mongodb').MongoClient;
const mongodbUri = require('mongodb-uri');

let _db;

function initDb(dbUrl, callback){ // eslint-disable-line
    if(_db){
        console.warn('Trying to init DB again!');
        return callback(null, _db);
    }
    // Convert the URL if in test environment
    const convertedDbUrl = getDbUri(dbUrl);
    console.log('initDb: connecting with URL:', convertedDbUrl);
    MongoClient.connect(convertedDbUrl, { useNewUrlParser: true, useUnifiedTopology: true }, connected);
    function connected(err, client){
        if(err){
            console.log('Failed connecting to the DB', err);
            return callback(err);
        }

        // select DB
        const dbUriObj = mongodbUri.parse(convertedDbUrl);

        // Set the DB depending on ENV
        const db = client.db(dbUriObj.database);

        // setup the collections
        db.users = db.collection('users');
        db.products = db.collection('products');
        db.variants = db.collection('variants');
        db.orders = db.collection('orders');
        db.transactions = db.collection('transactions');
        db.pages = db.collection('pages');
        db.menu = db.collection('menu');
        db.customers = db.collection('customers');
        db.cart = db.collection('cart');
        db.sessions = db.collection('sessions');
        db.discounts = db.collection('discounts');
        db.reviews = db.collection('reviews');

        _db = db;
        return callback(null, _db);
    }
};

function getDbUri(dbUrl){
    const dbUriObj = mongodbUri.parse(dbUrl);
    // if in testing, set the testing DB and change host to localhost for testing
    if(process.env.NODE_ENV === 'test'){
        console.log('getDbUri: NODE_ENV is test, converting', dbUrl);
        dbUriObj.database = 'expresscart-test';
        // Change the host to localhost for testing when not in Docker
        // We assume that the MongoDB is exposed on localhost:27017
        if (dbUriObj.hosts && dbUriObj.hosts.length > 0) {
            dbUriObj.hosts[0].host = 'localhost';
        }
        console.log('getDbUri: converted to', mongodbUri.format(dbUriObj));
    }
    return mongodbUri.format(dbUriObj);
}

function getDb(){
    return _db;
}

module.exports = {
    getDb,
    initDb,
    getDbUri
};
