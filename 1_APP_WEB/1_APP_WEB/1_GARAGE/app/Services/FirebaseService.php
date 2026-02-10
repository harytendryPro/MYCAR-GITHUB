<?php

namespace App\Services;

use Kreait\Firebase\Factory;
use Kreait\Firebase\Firestore;
use Kreait\Firebase\Auth;
use Exception;

class FirebaseService
{
    protected $firestore;
    protected Auth $auth;

    public function __construct()
    {
        try {
            $credentialsPath = storage_path('app/firebase/car.json');
            
            if (!file_exists($credentialsPath)) {
                throw new Exception("Firebase credentials file not found at: {$credentialsPath}");
            }

            $factory = (new Factory)->withServiceAccount($credentialsPath);
            $this->firestore = $factory->createFirestore();
            $this->auth = $factory->createAuth();
        } catch (Exception $e) {
            throw new Exception("Firebase Firestore initialization error: " . $e->getMessage());
        }
    }

    /**
     * Récupérer l'instance Firestore
     */
    public function getFirestore()
    {
        return $this->firestore;
    }

    // ========================================
    // MÉTHODES POUR FIREBASE AUTHENTICATION
    // ========================================

    /**
     * Récupérer tous les utilisateurs depuis Authentication
     */
    public function getAllAuthUsers()
    {
        try {
            $users = $this->auth->listUsers($defaultMaxResults = 1000, $defaultBatchSize = 1000);
            
            $result = [];
            foreach ($users as $user) {
                $result[] = [
                    'id' => $user->uid,
                    'email' => $user->email,
                    'displayName' => $user->displayName,
                    'phoneNumber' => $user->phoneNumber,
                    'photoUrl' => $user->photoUrl,
                    'emailVerified' => $user->emailVerified,
                    'disabled' => $user->disabled,
                    'createdAt' => $user->metadata->createdAt,
                    'lastLoginAt' => $user->metadata->lastLoginAt,
                ];
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error fetching auth users: " . $e->getMessage());
        }
    }

    /**
     * Récupérer un utilisateur par UID depuis Authentication
     */
    public function getAuthUserById(string $uid)
    {
        try {
            $user = $this->auth->getUser($uid);
            
            return [
                'id' => $user->uid,
                'email' => $user->email,
                'displayName' => $user->displayName,
                'phoneNumber' => $user->phoneNumber,
                'photoUrl' => $user->photoUrl,
                'emailVerified' => $user->emailVerified,
                'disabled' => $user->disabled,
                'createdAt' => $user->metadata->createdAt,
                'lastLoginAt' => $user->metadata->lastLoginAt,
            ];
        } catch (Exception $e) {
            throw new Exception("Error fetching auth user {$uid}: " . $e->getMessage());
        }
    }

    /**
     * Récupérer un utilisateur par email depuis Authentication
     */
    public function getAuthUserByEmail(string $email)
    {
        try {
            $user = $this->auth->getUserByEmail($email);
            
            return [
                'id' => $user->uid,
                'email' => $user->email,
                'displayName' => $user->displayName,
                'phoneNumber' => $user->phoneNumber,
                'photoUrl' => $user->photoUrl,
                'emailVerified' => $user->emailVerified,
                'disabled' => $user->disabled,
                'createdAt' => $user->metadata->createdAt,
                'lastLoginAt' => $user->metadata->lastLoginAt,
            ];
        } catch (Exception $e) {
            throw new Exception("Error fetching auth user by email {$email}: " . $e->getMessage());
        }
    }

    /**
     * Créer un utilisateur dans Authentication
     */
    public function createAuthUser(array $data)
    {
        try {
            $properties = [];
            
            if (isset($data['email'])) {
                $properties['email'] = $data['email'];
            }
            
            if (isset($data['password'])) {
                $properties['password'] = $data['password'];
            }
            
            if (isset($data['displayName'])) {
                $properties['displayName'] = $data['displayName'];
            }
            
            if (isset($data['phoneNumber'])) {
                $properties['phoneNumber'] = $data['phoneNumber'];
            }
            
            $userRecord = $this->auth->createUser($properties);
            
            return [
                'id' => $userRecord->uid,
                'email' => $userRecord->email,
                'displayName' => $userRecord->displayName,
            ];
        } catch (Exception $e) {
            throw new Exception("Error creating auth user: " . $e->getMessage());
        }
    }

    /**
     * Mettre à jour un utilisateur dans Authentication
     */
    public function updateAuthUser(string $uid, array $data)
    {
        try {
            $properties = [];
            
            if (isset($data['email'])) {
                $properties['email'] = $data['email'];
            }
            
            if (isset($data['password'])) {
                $properties['password'] = $data['password'];
            }
            
            if (isset($data['displayName'])) {
                $properties['displayName'] = $data['displayName'];
            }
            
            if (isset($data['phoneNumber'])) {
                $properties['phoneNumber'] = $data['phoneNumber'];
            }
            
            $userRecord = $this->auth->updateUser($uid, $properties);
            
            return [
                'id' => $userRecord->uid,
                'email' => $userRecord->email,
                'displayName' => $userRecord->displayName,
            ];
        } catch (Exception $e) {
            throw new Exception("Error updating auth user {$uid}: " . $e->getMessage());
        }
    }

    /**
     * Supprimer un utilisateur de Authentication
     */
    public function deleteAuthUser(string $uid)
    {
        try {
            $this->auth->deleteUser($uid);
            return true;
        } catch (Exception $e) {
            throw new Exception("Error deleting auth user {$uid}: " . $e->getMessage());
        }
    }

    // ========================================
    // MÉTHODES FIRESTORE
    // ========================================

    public function getAll(string $collection)
    {
        try {
            $documents = $this->firestore->database()->collection($collection)->documents();
            
            $result = [];
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                }
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error fetching all from {$collection}: " . $e->getMessage());
        }
    }

    public function getById(string $collection, string $id)
    {
        try {
            $document = $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->snapshot();
            
            if (!$document->exists()) {
                return null;
            }
            
            return array_merge(
                ['id' => $document->id()],
                $document->data()
            );
        } catch (Exception $e) {
            throw new Exception("Error fetching {$collection}/{$id}: " . $e->getMessage());
        }
    }

    public function create(string $collection, array $data)
    {
        try {
            $data['created_at'] = new \DateTime();
            $docRef = $this->firestore->database()->collection($collection)->add($data);
            
            return array_merge(
                ['id' => $docRef->id()],
                $data
            );
        } catch (Exception $e) {
            throw new Exception("Error creating in {$collection}: " . $e->getMessage());
        }
    }

    public function createWithId(string $collection, string $id, array $data)
    {
        try {
            $data['created_at'] = new \DateTime();
            
            $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->set($data);
            
            return array_merge(['id' => $id], $data);
        } catch (Exception $e) {
            throw new Exception("Error creating {$collection}/{$id}: " . $e->getMessage());
        }
    }

    public function update(string $collection, string $id, array $data)
    {
        try {
            $docSnapshot = $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->snapshot();
            
            if (!$docSnapshot->exists()) {
                throw new Exception("Document {$id} not found in {$collection}");
            }
            
            $data['updated_at'] = new \DateTime();
            
            $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->set($data, ['merge' => true]);
            
            return $this->getById($collection, $id);
        } catch (Exception $e) {
            throw new Exception("Error updating {$collection}/{$id}: " . $e->getMessage());
        }
    }

    public function delete(string $collection, string $id)
    {
        try {
            $docSnapshot = $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->snapshot();
            
            if (!$docSnapshot->exists()) {
                throw new Exception("Document {$id} not found in {$collection}");
            }
            
            $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->delete();
            
            return true;
        } catch (Exception $e) {
            throw new Exception("Error deleting {$collection}/{$id}: " . $e->getMessage());
        }
    }

    public function where(string $collection, string $field, string $operator, $value)
    {
        try {
            $query = $this->firestore->database()
                ->collection($collection)
                ->where($field, $operator, $value);
            
            $documents = $query->documents();
            
            $result = [];
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                }
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error querying {$collection}: " . $e->getMessage());
        }
    }

    public function whereMultiple(string $collection, array $conditions)
    {
        try {
            $query = $this->firestore->database()->collection($collection);
            
            foreach ($conditions as $condition) {
                [$field, $operator, $value] = $condition;
                $query = $query->where($field, $operator, $value);
            }
            
            $documents = $query->documents();
            
            $result = [];
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                }
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error querying {$collection}: " . $e->getMessage());
        }
    }

    public function orderBy(string $collection, string $field, string $direction = 'ASC', int $limit = null)
    {
        try {
            $query = $this->firestore->database()
                ->collection($collection)
                ->orderBy($field, $direction);
            
            if ($limit) {
                $query = $query->limit($limit);
            }
            
            $documents = $query->documents();
            
            $result = [];
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                }
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error ordering {$collection}: " . $e->getMessage());
        }
    }

    public function count(string $collection)
    {
        try {
            $documents = $this->firestore->database()->collection($collection)->documents();
            return iterator_count($documents);
        } catch (Exception $e) {
            throw new Exception("Error counting {$collection}: " . $e->getMessage());
        }
    }

    public function exists(string $collection, string $id)
    {
        try {
            $document = $this->firestore->database()
                ->collection($collection)
                ->document($id)
                ->snapshot();
            
            return $document->exists();
        } catch (Exception $e) {
            throw new Exception("Error checking existence: " . $e->getMessage());
        }
    }

    public function whereIn(string $collection, string $field, array $values)
    {
        try {
            if (count($values) > 10) {
                throw new Exception("whereIn supports maximum 10 values in Firestore");
            }
            
            $query = $this->firestore->database()
                ->collection($collection)
                ->where($field, 'in', $values);
            
            $documents = $query->documents();
            
            $result = [];
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                }
            }
            
            return $result;
        } catch (Exception $e) {
            throw new Exception("Error querying {$collection} with IN: " . $e->getMessage());
        }
    }

    public function paginate(string $collection, int $limit, string $startAfter = null)
    {
        try {
            $query = $this->firestore->database()->collection($collection)->limit($limit);
            
            if ($startAfter) {
                $lastDoc = $this->firestore->database()
                    ->collection($collection)
                    ->document($startAfter)
                    ->snapshot();
                
                $query = $query->startAfter($lastDoc);
            }
            
            $documents = $query->documents();
            
            $result = [];
            $lastDocId = null;
            
            foreach ($documents as $document) {
                if ($document->exists()) {
                    $result[] = array_merge(
                        ['id' => $document->id()],
                        $document->data()
                    );
                    $lastDocId = $document->id();
                }
            }
            
            return [
                'data' => $result,
                'last_doc_id' => $lastDocId,
                'has_more' => count($result) === $limit
            ];
        } catch (Exception $e) {
            throw new Exception("Error paginating {$collection}: " . $e->getMessage());
        }
    }

    public function batch(array $operations)
    {
        try {
            $batch = $this->firestore->database()->batch();
            
            foreach ($operations as $operation) {
                $type = $operation[0];
                $collection = $operation[1];
                
                switch ($type) {
                    case 'create':
                        $data = $operation[2];
                        $docRef = $this->firestore->database()->collection($collection)->newDocument();
                        $batch->create($docRef, $data);
                        break;
                        
                    case 'update':
                        $id = $operation[2];
                        $data = $operation[3];
                        $docRef = $this->firestore->database()->collection($collection)->document($id);
                        $batch->update($docRef, $data);
                        break;
                        
                    case 'delete':
                        $id = $operation[2];
                        $docRef = $this->firestore->database()->collection($collection)->document($id);
                        $batch->delete($docRef);
                        break;
                }
            }
            
            $batch->commit();
            return true;
        } catch (Exception $e) {
            throw new Exception("Error executing batch: " . $e->getMessage());
        }
    }
}