import firebase_admin
from firebase_admin import credentials, firestore

# Initialiser Firebase
cred = credentials.Certificate('F:/S5/Mr_Rojo/exam_final/1_APP_WEB/1_GARAGE/storage/app/firebase/car.json')
firebase_admin.initialize_app(cred)

db = firestore.client()

print("=" * 60)
print("STRUCTURE COMPLÈTE FIRESTORE")
print("=" * 60)
print()

# Pour chaque collection principale
for collection_ref in db.collections():
    collection_name = collection_ref.id
    print(f"📁 Collection: {collection_name}")
    
    # Compter TOUS les documents (pas de limite)
    all_docs = list(collection_ref.stream())
    total_docs = len(all_docs)
    
    if total_docs == 0:
        print(f"   ❌ VIDE - 0 documents")
    else:
        print(f"   ✅ {total_docs} document(s)")
        
        # Afficher un aperçu des IDs des documents
        doc_ids = [doc.id for doc in all_docs[:5]]
        print(f"   Exemples d'IDs: {', '.join(doc_ids)}")
        
        if total_docs > 5:
            print(f"   ... et {total_docs - 5} autres")
    
    # Explorer les sous-collections
    has_subcollections = False
    for doc in all_docs[:10]:  # Vérifier les 10 premiers documents
        subcollections = list(doc.reference.collections())
        
        if subcollections:
            if not has_subcollections:
                print(f"   📂 Sous-collections trouvées:")
                has_subcollections = True
            
            print(f"      📄 Document: {doc.id}")
            for subcol in subcollections:
                sub_docs = list(subcol.stream())
                print(f"         └─ 📁 {subcol.id} ({len(sub_docs)} doc(s))")
    
    print()

print("=" * 60)
print("RÉSUMÉ")
print("=" * 60)

# Résumé final
all_collections = list(db.collections())
total_collections = len(all_collections)

print(f"Total de collections: {total_collections}")

for collection_ref in all_collections:
    count = len(list(collection_ref.stream()))
    status = "✅ REMPLIE" if count > 0 else "❌ VIDE"
    print(f"  • {collection_ref.id}: {count} documents - {status}")

print("=" * 60)