enum DErrorComponent { Server, SDK, Database }

enum DRunErrorCode {
  // Network-related errors
  networkTimeout, // Timeout error for config requests
  networkConnectionFailed, // Connection failure (e.g., no internet connection)

  // http errors
  badResponse,
  badRequest,
  notFound,
  serverError,
  unauthorized,
  forbidden,
  invalidData,
  badCertificate,
  // Authentication|Account errors
  invalidCredentials, // Invalid credentials provided
  sessionExpired, // User session has expired
  noLoggedInUser,
  noUserDetailsFetchedFromServer,
  // noLoggedInUserOffline,
  accountDisabled,

  // Database-related errors
  noActiveDatabaseInstance, // Failed to connect to the database
  databaseConnectionFailed, // Failed to connect to the database
  databaseQueryFailed, // Database query failed
  databaseInternalError, // Internal database error
  // Generic errors
  unexpected, // General unknown error

  // Other potential categories can be added
  validationError, // Form validation error
  syncError, // Form validation error
  systemFileError, // Form validation error
  apiError, // Error during API interaction

  // A record whose upload could not be built on the phone, before any
  // request (UploadNotBuilt): it fails alone, with one of these.
  uploadFormVersionMissing, // its pinned form version is not on the phone
  uploadInvalidHousehold, // a household value is not a valid uid
  uploadAssignmentMissing, // a household record's assignment not on the phone
  uploadNoAssignment, // a household record that names no assignment
}
