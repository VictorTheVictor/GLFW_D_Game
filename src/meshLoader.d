import derelict.glfw3.glfw3;
import derelict.opengl3.gl3;
import derelict.assimp3.assimp;

import linearAlgebra;
import std.conv;
import textureLoader;
import std.string;

const int MAX_BONE_INFLUENCE = 4;

struct Vertex
{
	// position
	vec3 Position;
	// normal
	vec3 Normal;
	// texCoords
	vec2 TexCoords;
	// tangent
	vec3 Tangent;
	// bitangent
	vec3 Bitangent;
	//bone indexes which will influence this vertex
	int[MAX_BONE_INFLUENCE] m_BoneIDs;
	//weights from each bone
	float[MAX_BONE_INFLUENCE] m_Weights;
};

struct Texture
{
	uint id;
	string type;
	string path;
};

struct Mesh
{
	Vertex[] vertices;
	uint[] indices;
	Texture[] textures;
	uint VAO, VBO, EBO;

	this(Vertex[] vertices, uint[] indices, Texture[] textures)
	{
		this.vertices = vertices;
		this.indices = indices;
		this.textures = textures;

		// now that we have all the required data, set the vertex buffers and its attribute pointers.
		setupMesh();
	}

	// render the mesh
	void Draw(GLuint shader)
	{
		// bind appropriate textures
		uint diffuseNr  = 1;
		uint specularNr = 1;
		uint normalNr   = 1;
		uint heightNr   = 1;
		for(uint i = 0; i < textures.length; i++)
		{
			glActiveTexture(GL_TEXTURE0 + i); // active proper texture unit before binding
			// retrieve texture number (the N in diffuse_textureN)
			string number;
			string name = textures[i].type;
			if(name == "texture_diffuse")
				number = to!string(diffuseNr++);
			else if(name == "texture_specular")
				number = to!string(specularNr++); // transfer uint to string
			else if(name == "texture_normal")
				number = to!string(normalNr++); // transfer uint to string
			 else if(name == "texture_height")
				number = to!string(heightNr++); // transfer uint to string

			// now set the sampler to the correct texture unit
			glUniform1i(glGetUniformLocation(shader, (name ~ number).toStringz), i);
			// and finally bind the texture
			glBindTexture(GL_TEXTURE_2D, textures[i].id);
		}

		// draw mesh
		glBindVertexArray(VAO);
		glDrawElements(GL_TRIANGLES, cast(int) indices.length, GL_UNSIGNED_INT, cast(GLvoid*) 0);
		glBindVertexArray(0);

		// always good practice to set everything back to defaults once configured.
		glActiveTexture(GL_TEXTURE0);
	}

	// initializes all the buffer objects/arrays
	void setupMesh()
	{
		// create buffers/arrays
		glGenVertexArrays(1, &VAO);
		glGenBuffers(1, &VBO);
		glGenBuffers(1, &EBO);

		glBindVertexArray(VAO);
		// load data into vertex buffers
		glBindBuffer(GL_ARRAY_BUFFER, VBO);
		// A great thing about structs is that their memory layout is sequential for all its items.
		// The effect is that we can simply pass a pointer to the struct and it translates perfectly to a vec3/2 array which
		// again translates to 3/2 floats which translates to a byte array.
		glBufferData(GL_ARRAY_BUFFER, vertices.length * Vertex.sizeof, &vertices[0], GL_STATIC_DRAW);

		glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, EBO);
		glBufferData(GL_ELEMENT_ARRAY_BUFFER, indices.length * uint.sizeof, &indices[0], GL_STATIC_DRAW);

		glEnableVertexAttribArray(0);
		glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, Vertex.sizeof,  cast(GLvoid*) 0);
		// vertex normals
		glEnableVertexAttribArray(1);
		glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, Vertex.sizeof,  cast(GLvoid*) Vertex.Normal.offsetof);
		// vertex texture coords
		glEnableVertexAttribArray(2);
		glVertexAttribPointer(2, 2, GL_FLOAT, GL_FALSE, Vertex.sizeof,  cast(GLvoid*) Vertex.TexCoords.offsetof);
		// vertex tangent
		glEnableVertexAttribArray(3);
		glVertexAttribPointer(3, 3, GL_FLOAT, GL_FALSE, Vertex.sizeof,  cast(GLvoid*) Vertex.Tangent.offsetof);
		// vertex bitangent
		glEnableVertexAttribArray(4);
		glVertexAttribPointer(4, 3, GL_FLOAT, GL_FALSE, Vertex.sizeof,  cast(GLvoid*) Vertex.Bitangent.offsetof);
		// ids
		glEnableVertexAttribArray(5);
		glVertexAttribIPointer(5, 4, GL_INT, Vertex.sizeof, cast(GLvoid*) Vertex.m_BoneIDs.offsetof);

		// weights
		glEnableVertexAttribArray(6);
		glVertexAttribPointer(6, 4, GL_FLOAT, GL_FALSE, Vertex.sizeof, cast(GLvoid*) Vertex.m_Weights.offsetof);
		glBindVertexArray(0);
	}
};




















struct Model
{
	// model data
	Texture[] textures_loaded;	// stores all the textures loaded so far, optimization to make sure textures aren't loaded more than once.
	Mesh[]    meshes;
	string directory;
	bool gammaCorrection;

	// constructor, expects a filepath to a 3D model.
	this(string path, bool gamma = false)
	{
		gammaCorrection = gamma;
		loadModel(path);
	}

	// draws the model, and thus all its meshes
	void Draw(GLuint shader)
	{
		for(uint i = 0; i < meshes.length; i++)
			meshes[i].Draw(shader);
	}

	// loads a model with supported ASSIMP extensions from file and stores the resulting meshes in the meshes vector.
	void loadModel(string path)
	{
		// read file via ASSIMP
		Importer importer;
		const aiScene* scene = importer.ReadFile(path, aiProcess_Triangulate | aiProcess_GenSmoothNormals | aiProcess_FlipUVs | aiProcess_CalcTangentSpace);
		// check for errors
		// retrieve the directory path of the filepath

		// process ASSIMP's root node recursively
		processNode(&scene.mRootNode, &scene);
	}

	// processes a node in a recursive fashion. Processes each individual mesh located at the node and repeats this process on its children nodes (if any).
	void processNode(aiNode *node, const aiScene *scene)
	{
		// process each mesh located at the current node
		for(uint i = 0; i < node.mNumMeshes; i++)
		{
			// the node object only contains indices to index the actual objects in the scene.
			// the scene contains all the data, node is just to keep stuff organized (like relations between nodes).
			aiMesh* mesh = scene.mMeshes[node.mMeshes[i]];
			meshes.push_back(processMesh(mesh, scene));
		}
		// after we've processed all of the meshes (if any) we then recursively process each of the children nodes
		for(uint i = 0; i < node.mNumChildren; i++)
		{
			processNode(node.mChildren[i], scene);
		}

	}

	Mesh processMesh(aiMesh *mesh, const aiScene *scene)
	{
		// data to fill
		Vertex[] vertices;
		uint[] indices;
		Texture[] textures;

		// walk through each of the mesh's vertices
		for(uint i = 0; i < mesh.mNumVertices; i++)
		{
			Vertex vertex;
			vec3 vector; // we declare a placeholder vector since assimp uses its own vector class that doesn't directly convert to glm's vec3 class so we transfer the data to this placeholder vec3 first.
			// positions
			vector.x = mesh.mVertices[i].x;
			vector.y = mesh.mVertices[i].y;
			vector.z = mesh.mVertices[i].z;
			vertex.Position = vector;
			// normals
			if (mesh.HasNormals())
			{
				vector.x = mesh.mNormals[i].x;
				vector.y = mesh.mNormals[i].y;
				vector.z = mesh.mNormals[i].z;
				vertex.Normal = vector;
			}
			// texture coordinates
			if(mesh.mTextureCoords[0]) // does the mesh contain texture coordinates?
			{
				vec2 vec;
				// a vertex can contain up to 8 different texture coordinates. We thus make the assumption that we won't
				// use models where a vertex can have multiple texture coordinates so we always take the first set (0).
				vec.x = mesh.mTextureCoords[0][i].x;
				vec.y = mesh.mTextureCoords[0][i].y;
				vertex.TexCoords = vec;
				// tangent
				vector.x = mesh.mTangents[i].x;
				vector.y = mesh.mTangents[i].y;
				vector.z = mesh.mTangents[i].z;
				vertex.Tangent = vector;
				// bitangent
				vector.x = mesh.mBitangents[i].x;
				vector.y = mesh.mBitangents[i].y;
				vector.z = mesh.mBitangents[i].z;
				vertex.Bitangent = vector;
			}
			else
				vertex.TexCoords = vec2(0.0f, 0.0f);

			vertices.push_back(vertex);
		}
		// now wak through each of the mesh's faces (a face is a mesh its triangle) and retrieve the corresponding vertex indices.
		for(uint i = 0; i < mesh.mNumFaces; i++)
		{
			aiFace face = mesh.mFaces[i];
			// retrieve all indices of the face and store them in the indices vector
			for(uint j = 0; j < face.mNumIndices; j++)
				indices.push_back(face.mIndices[j]);
		}
		// process materials
		aiMaterial* material = scene.mMaterials[mesh.mMaterialIndex];
		// we assume a convention for sampler names in the shaders. Each diffuse texture should be named
		// as 'texture_diffuseN' where N is a sequential number ranging from 1 to MAX_SAMPLER_NUMBER.
		// Same applies to other texture as the following list summarizes:
		// diffuse: texture_diffuseN
		// specular: texture_specularN
		// normal: texture_normalN

		// 1. diffuse maps
		Texture[] diffuseMaps = loadMaterialTextures(material, aiTextureType_DIFFUSE, "texture_diffuse");
		textures.insert(textures.end(), diffuseMaps.begin(), diffuseMaps.end());
		// 2. specular maps
		Texture[] specularMaps = loadMaterialTextures(material, aiTextureType_SPECULAR, "texture_specular");
		textures.insert(textures.end(), specularMaps.begin(), specularMaps.end());
		// 3. normal maps
		Texture[] normalMaps = loadMaterialTextures(material, aiTextureType_HEIGHT, "texture_normal");
		textures.insert(textures.end(), normalMaps.begin(), normalMaps.end());
		// 4. height maps
		Texture[] heightMaps = loadMaterialTextures(material, aiTextureType_AMBIENT, "texture_height");
		textures.insert(textures.end(), heightMaps.begin(), heightMaps.end());

		// return a mesh object created from the extracted mesh data
		return Mesh(vertices, indices, textures);
	}

	// checks all material textures of a given type and loads the textures if they're not loaded yet.
	// the required info is returned as a Texture struct.
	Texture[] loadMaterialTextures(aiMaterial *mat, aiTextureType type, string typeName)
	{
		Texture[] textures;
		for(uint i = 0; i < mat.GetTextureCount(type); i++)
		{
			aiString str;
			mat.GetTexture(type, i, &str);
			// check if texture was loaded before and if so, continue to next iteration: skip loading a new texture
			bool skip = false;
			for(uint j = 0; j < textures_loaded.size(); j++)
			{
				if(strcmp(textures_loaded[j].path.data(), str.C_Str()) == 0)
				{
					textures.push_back(textures_loaded[j]);
					skip = true; // a texture with the same filepath has already been loaded, continue to next one. (optimization)
					break;
				}
			}
			if(!skip)
			{   // if texture hasn't been loaded already, load it
				Texture texture;
				texture.id = TextureFromFile(str.C_Str(), this.directory);
				texture.type = typeName;
				texture.path = str.C_Str();
				textures.push_back(texture);
				textures_loaded.push_back(texture);  // store it as texture loaded for entire model, to ensure we won't unnecessary load duplicate textures.
			}
		}
		return textures;
	}
};


uint TextureFromFile(const char *path, string directory, bool gamma)
{
	string filename = string(path);
	filename = directory + '/' + filename;

	uint textureID;
	glGenTextures(1, &textureID);

	int width, height, nrComponents;
	ubyte *data = stbi_load(filename.c_str(), &width, &height, &nrComponents, 0);
	GLenum format;
	if (nrComponents == 1)
		format = GL_RED;
	else if (nrComponents == 3)
		format = GL_RGB;
	else if (nrComponents == 4)
		format = GL_RGBA;

	glBindTexture(GL_TEXTURE_2D, textureID);
	glTexImage2D(GL_TEXTURE_2D, 0, format, width, height, 0, format, GL_UNSIGNED_BYTE, data);
	glGenerateMipmap(GL_TEXTURE_2D);

	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

	stbi_image_free(data);

	return textureID;
}
